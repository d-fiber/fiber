// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'dart:async';

import 'package:fiber_core_services/src/scope/lifecycle_callbacks.dart';
import 'package:fiber_core_services/src/scope/release.dart';
import 'package:fiber_core_services/src/service/errors/service_setup_error.dart';
import 'package:fiber_core_services/src/service/service_impl.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:meta/meta.dart';

/// What a [ServiceSlot] calls once it holds its service, so that its scope
/// disposes of it before the services held earlier.
@internal
typedef ServiceHeld = void Function(ServiceSlot<Object> slot);

/// The place of one service in a `ServiceScope`: empty, holding what
/// creates it on its first read, or holding it.
///
/// Only the generated `Services` uses it, through the slots its scope gives.
final class ServiceSlot<T extends Object> {
  /// Tells the scope that this slot now holds its service.
  final ServiceHeld _onHeld;

  /// What [service] throws in its `NotInitializedError` when the slot is
  /// empty.
  final String _remedy;

  /// The service, `null` until it is set or created.
  T? _service;

  /// What creates the service on its first read, `null` once it is created
  /// or when the service is not lazy.
  T Function()? _create;

  /// The service as its class, whose `dispose()` the slot runs, `null` for
  /// a fake of a test.
  ServiceImpl? _implementation;

  /// What disposes of a fake of a test, `null` when it needs nothing.
  Release? _dispose;

  /// Whether [_create] is running, so that a read during it is a cycle.
  bool _isCreating = false;

  /// An empty slot, which tells `onHeld` once it holds its service and
  /// gives `remedy` to the `NotInitializedError` of an empty read.
  ///
  /// Only `ServiceScope.slot` creates one.
  @internal
  ServiceSlot({required this._onHeld, required this._remedy});

  /// The service, created now when it is lazy and never read.
  ///
  /// Throws a [NotInitializedError] naming [T] when the slot is empty,
  /// which means `Services.initialize()` has not run, and a
  /// [ServiceCycleError] when creating a lazy service reads it again
  /// through the services it needs.
  @pragma('vm:prefer-inline')
  @pragma('dart2js:prefer-inline')
  T get service => _service ?? _createService();

  /// Whether the slot holds a service, or what creates it.
  bool get isFilled => _service != null || _create != null;

  /// Fills the slot with [service], a fake of a test, disposed of by
  /// [dispose] when it holds something.
  ///
  /// Nothing else is called on [service]: neither its `initialize()` nor its
  /// `dispose()`. Throws a [ServiceAlreadyRegisteredError] when the slot is
  /// already filled.
  void set({required T service, Release? dispose}) {
    checkEmpty();
    _hold(service: service, implementation: null, dispose: dispose);
  }

  /// Fills the slot with [service] now, [implementation] being the class of
  /// a service with no `initialize()` of its own, so none is run: its
  /// `isInitialized` turns `true` at once, and its `dispose()` runs when the
  /// scope is disposed of.
  ///
  /// [service] is [implementation], or a class that wraps it, such as one
  /// that times its calls. Throws a [ServiceAlreadyRegisteredError] when the
  /// slot is already filled.
  void fill({required T service, required ServiceImpl implementation}) {
    checkEmpty();
    markServiceInitialized(implementation);
    _hold(service: service, implementation: null, dispose: () => releaseService(implementation));
  }

  /// Runs the `initialize()` of [implementation] once, through [timing]
  /// when it is timed, then fills the slot with [service], so that the slot
  /// is only read once the service is ready.
  ///
  /// When `initialize()` throws, the slot stays empty and the service is not
  /// disposed of. Throws a [ServiceAlreadyRegisteredError] when the slot was
  /// filled meanwhile.
  Future<void> start({required T service, required ServiceImpl implementation, ServiceTiming? timing}) async {
    await (timing == null ? initializeService(implementation) : timing(() => initializeService(implementation)));
    checkEmpty();
    _hold(service: service, implementation: implementation, dispose: null);
  }

  /// Fills the slot with [create], which builds the class of the service
  /// the first time it is read, then [wrap], which turns it into the class
  /// that wraps it, such as one that times its calls.
  ///
  /// Throws a [ServiceAlreadyRegisteredError] when the slot is already
  /// filled.
  void setLazy<I extends ServiceImpl>({required I Function() create, T Function(I implementation)? wrap}) {
    checkEmpty();
    _create = () {
      final implementation = create();
      unawaited(initializeService(implementation));
      final service = wrap == null ? implementation as T : wrap(implementation);
      _hold(service: service, implementation: implementation, dispose: null);
      return service;
    };
  }

  /// Empties the slot and gives what disposes of the service it held,
  /// `null` when it held none or nothing disposes of it.
  ///
  /// Only `ServiceScope` calls it, which runs the disposals the last held
  /// first.
  @internal
  Release? empty() {
    final implementation = _implementation;
    final dispose = _dispose;
    _service = null;
    _create = null;
    _implementation = null;
    _dispose = null;
    if (implementation != null) return () => disposeService(implementation);
    return dispose;
  }

  /// Throws a [ServiceAlreadyRegisteredError] when the slot is already
  /// filled: a second service would hide the first, never disposed of.
  void checkEmpty() {
    if (isFilled) {
      throw ServiceAlreadyRegisteredError(T);
    }
  }

  /// Creates the lazy service, or throws when there is nothing to create.
  T _createService() {
    final create = _create;
    if (create == null) {
      throw NotInitializedError(name: '$T', remedy: _remedy);
    }
    if (_isCreating) {
      throw ServiceCycleError(T);
    }
    _isCreating = true;
    try {
      return create();
    } finally {
      _isCreating = false;
    }
  }

  /// Keeps [service], its [implementation] and its [dispose], and tells the
  /// scope it holds it.
  void _hold({required T service, required ServiceImpl? implementation, required Release? dispose}) {
    _create = null;
    _service = service;
    _implementation = implementation;
    _dispose = dispose;
    _onHeld(this);
  }
}
