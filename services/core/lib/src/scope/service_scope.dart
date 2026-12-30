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

import 'package:fiber_core_services/src/scope/lifecycle_callbacks.dart';
import 'package:fiber_core_services/src/scope/release.dart';
import 'package:fiber_core_services/src/scope/scope_hooks.dart';
import 'package:fiber_core_services/src/scope/service_slot.dart';
import 'package:fiber_core_services/src/service/errors/service_setup_error.dart';
import 'package:fiber_observable/fiber_observable.dart';

/// The services of a program, one [ServiceSlot] each, for the code the
/// generator writes.
///
/// The generated `Services` holds one scope and takes a slot from it for
/// each service:
///
/// ```dart
/// abstract final class Services {
///   static final ServiceScope _scope = ServiceScope();
///   static final ServiceSlot<InvoiceService> _invoice = _scope.slot();
///
///   static Future<void> initialize() => _scope.initialize(_create);
///
///   static Future<void> dispose() => _scope.dispose();
/// }
/// ```
///
/// [dispose] disposes of the services the last held first, so that a
/// service is still there while the ones that need it release.
final class ServiceScope {
  /// What a read of an empty slot tells to do, in its `NotInitializedError`.
  final String _remedy;

  /// What the package of the services adds around [initialize] and
  /// [dispose].
  final ScopeHooks _hooks;

  /// Every slot taken from this scope.
  final List<ServiceSlot<Object>> _slots = [];

  /// The slots that hold a service, in the order they started holding it.
  final List<ServiceSlot<Object>> _held = [];

  /// The [initialize] still running, `null` when none is.
  Future<void>? _initializing;

  /// The [dispose] still running, `null` when none is.
  Future<void>? _disposing;

  /// What [isInitialized] shows.
  final ObservableBoolean _isInitialized = ObservableBoolean();

  /// Whether [initialize] completed and [dispose] was not called since, now
  /// and as it changes; a failed [initialize] and the services put by hand
  /// in their slots leave it `false`.
  late final Observable<bool> isInitialized = _isInitialized.observable();

  /// A scope whose empty slots tell `remedy` when read, with the `hooks` of
  /// the package of the services.
  ServiceScope({this._remedy = 'await Services.initialize() first', this._hooks = const ScopeHooks()});

  /// A new, empty slot for a [T].
  ServiceSlot<T> slot<T extends Object>() {
    final slot = ServiceSlot<T>(onHeld: _held.add, remedy: _remedy);
    _slots.add(slot);
    return slot;
  }

  /// Runs [create], which fills the slots, once at a time.
  ///
  /// Calling it again while it runs completes with the first call. Called
  /// while a [dispose] runs, it starts once that [dispose] completed. When
  /// [create] throws, the services it created are disposed of, the last
  /// held first, every slot is emptied, and the error is thrown, so that a
  /// later call starts again from empty slots.
  ///
  /// Throws a [ServiceAlreadyRegisteredError], before [create] runs, when a
  /// slot is already filled.
  Future<void> initialize(CreateServices create) {
    if (_initializing case final running?) return running;
    late final Future<void> initializing;
    initializing = _initialize(create).whenComplete(() {
      if (identical(_initializing, initializing)) _initializing = null;
    });
    return _initializing = initializing;
  }

  /// Disposes of the services, the last held first, and empties every slot,
  /// then ends what the hooks started.
  ///
  /// It waits for an [initialize] still running first. Every slot reads
  /// empty once it returns, until it is filled again. When a service throws
  /// while it is disposed of, the others still are, and the first error is
  /// thrown once they all are. Calling it again while it runs gives the
  /// future of the first call.
  Future<void> dispose() {
    if (_disposing case final running?) return running;
    late final Future<void> disposing;
    disposing = _disposeAfterStart().whenComplete(() {
      if (identical(_disposing, disposing)) _disposing = null;
    });
    return _disposing = disposing;
  }

  /// Runs [create] inside the hooks once a [dispose] still running
  /// completed, and disposes of what it created when it throws.
  Future<void> _initialize(CreateServices create) async {
    if (_disposing case final disposing?) await disposing.then<void>((_) {}, onError: (Object _) {});
    for (final slot in _slots) {
      slot.checkEmpty();
    }
    try {
      await _hooks.create(create);
    } on Object {
      try {
        await _release();
      } on Object {
        // The error of the start explains more than one of the disposal.
      }
      rethrow;
    }
    _isInitialized.set(true);
  }

  /// Waits for an [initialize] still running, then releases.
  Future<void> _disposeAfterStart() async {
    if (_initializing case final running?) await running.then<void>((_) {}, onError: (Object _) {});
    await _release();
  }

  /// Empties every slot, disposes of the services they held, the last held
  /// first, then ends what the hooks started.
  Future<void> _release() {
    _isInitialized.set(false);
    final disposals = [for (final slot in _held.reversed) ?slot.empty()];
    _held.clear();
    for (final slot in _slots) {
      slot.empty();
    }
    return release([...disposals, _hooks.dispose]);
  }
}
