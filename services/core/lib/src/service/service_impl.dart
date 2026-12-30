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

import 'package:fiber_observable/fiber_observable.dart';
import 'package:meta/meta.dart';

/// The base of every class marked `@Service()`.
///
/// It gives a service two moments to override: [initialize], to get ready
/// before anything reads it, and [dispose], to release what it holds when
/// the services stop. [isInitialized] tells when it is ready.
///
/// Each service exists once, and is read through the type it implements,
/// never as a `ServiceImpl`: the class below is read as a `RateService`.
///
/// ```dart
/// @Service()
/// final class RateServiceImpl extends ServiceImpl implements RateService {
///   Timer? _refresh;
///
///   @override
///   Future<void> initialize() async {
///     await _load();
///     _refresh = Timer.periodic(const Duration(hours: 1), (_) => _load());
///   }
///
///   @override
///   void dispose() => _refresh?.cancel();
/// }
/// ```
///
/// A value that has to be awaited, such as a key read from a vault, is read
/// in [initialize] into a `late final` field. Nothing reads the service
/// before its [initialize] completes, so the rest of the program reads that
/// value without `await`.
///
/// The constructor is `const`, so a service with no state of its own may be
/// a constant.
abstract base class ServiceImpl {
  /// A service with nothing to prepare nor to release, until a subclass
  /// overrides [initialize] or [dispose].
  const ServiceImpl();

  /// Prepares this service, once, before anything reads it: loads its data,
  /// connects its clients, starts its timers.
  ///
  /// The generated `Services.initialize()` runs it once; [isInitialized]
  /// turns `true` when it completes, and `false` again on
  /// `Services.dispose()`. The services that need this one are created only
  /// once it completes. Services that do not need one another run their
  /// [initialize] at the same time, so one must not count on another having
  /// run; `@Service(order:)` sets that order when it matters. A lazy service
  /// cannot override it.
  Future<void> initialize() async {}

  /// Whether [initialize] completed: `true` once it did, `false` again on
  /// `Services.dispose()`.
  ///
  /// ```dart
  /// if (rates.isInitialized.value) showRates();
  /// ```
  Observable<bool> get isInitialized => _stateOf(this).observable();

  /// Releases what this service holds, once, when `Services.dispose()`
  /// stops the services: cancels its timers and subscriptions, closes its
  /// clients.
  ///
  /// The services this one needs are released after it, so it can still use
  /// them here. A lazy service that was never read is never released, and
  /// neither is a service whose [initialize] threw.
  FutureOr<void> dispose() {}
}

/// What [ServiceImpl] tracks of one service. A service may be a constant,
/// so its state lives beside it rather than in a field.
final class _ServiceState {
  /// Whether [ServiceImpl.initialize] completed.
  bool _isInitialized = false;

  /// The observable of [isInitialized], made only once something reads
  /// [ServiceImpl.isInitialized], so that a service nothing observes costs
  /// no observable.
  ObservableBoolean? _isInitializedObservable;

  /// The [ServiceImpl.initialize] under way, or `null`.
  Future<void>? setup;

  /// The [ServiceImpl.dispose] under way, or `null`.
  Future<void>? teardown;

  /// Whether [ServiceImpl.initialize] completed.
  bool get isInitialized => _isInitialized;

  set isInitialized(bool isTrue) {
    _isInitialized = isTrue;
    _isInitializedObservable?.set(isTrue);
  }

  /// [isInitialized], now and as it changes.
  Observable<bool> observable() => (_isInitializedObservable ??= ObservableBoolean(_isInitialized)).observable();
}

final Expando<_ServiceState> _states = Expando('ServiceImpl');

_ServiceState _stateOf(ServiceImpl service) => _states[service] ??= _ServiceState();

/// Runs the [ServiceImpl.initialize] of [service] once: a second call while
/// it runs gives the same future, and one after it completed does nothing.
/// [ServiceImpl.isInitialized] turns `true` when it completes.
@internal
Future<void> initializeService(ServiceImpl service) {
  final state = _stateOf(service);
  if (state.setup case final running?) return running;
  if (state.isInitialized && state.teardown == null) return Future<void>.value();
  final done = Completer<void>();
  state.setup = done.future;
  unawaited(_runInitialize(service: service, state: state, done: done));
  return done.future;
}

/// Turns the [ServiceImpl.isInitialized] of [service] `false` again, then
/// runs its [ServiceImpl.dispose], once: a second call while it runs gives
/// the same future.
///
/// It waits for an [initializeService] still running first.
@internal
Future<void> disposeService(ServiceImpl service) {
  final state = _stateOf(service);
  if (state.teardown case final running?) return running;
  final done = Completer<void>();
  state.teardown = done.future;
  unawaited(_runDispose(service: service, state: state, done: done));
  return done.future;
}

/// Marks [service] initialized at once, without running its
/// [ServiceImpl.initialize]: the generated code fills a slot this way only
/// with a service that does not override it.
///
/// It falls back to [initializeService] while an initialize or a dispose
/// of [service] is still under way.
@internal
void markServiceInitialized(ServiceImpl service) {
  final state = _stateOf(service);
  if (state.setup != null || state.teardown != null) {
    unawaited(initializeService(service));
    return;
  }
  state.isInitialized = true;
}

/// Runs the [ServiceImpl.dispose] of a service filled by
/// [markServiceInitialized], and gives back what it returns: nothing to
/// await when it is synchronous, as the one of [ServiceImpl] is.
///
/// It falls back to [disposeService] while an initialize or a dispose of
/// [service] is still under way, and when its dispose returns a future, so
/// that a later initialize waits for it.
@internal
FutureOr<void> releaseService(ServiceImpl service) {
  final state = _stateOf(service);
  if (state.setup != null || state.teardown != null) return disposeService(service);
  state.isInitialized = false;
  final disposing = service.dispose();
  if (disposing is! Future<void>) return null;
  final teardown = _ended(disposing);
  state.teardown = teardown;
  unawaited(
    teardown.whenComplete(() {
      if (identical(state.teardown, teardown)) state.teardown = null;
    }),
  );
  return disposing;
}

Future<void> _runInitialize({
  required ServiceImpl service,
  required _ServiceState state,
  required Completer<void> done,
}) async {
  try {
    if (state.teardown case final teardown?) await _ended(teardown);
    await service.initialize();
    state
      ..setup = null
      ..isInitialized = true;
    done.complete();
  } on Object catch (error, stackTrace) {
    state.setup = null;
    done.completeError(error, stackTrace);
  }
}

Future<void> _runDispose({
  required ServiceImpl service,
  required _ServiceState state,
  required Completer<void> done,
}) async {
  if (state.setup case final setup?) await _ended(setup);
  state.isInitialized = false;
  try {
    await service.dispose();
    done.complete();
  } on Object catch (error, stackTrace) {
    done.completeError(error, stackTrace);
  } finally {
    state.teardown = null;
  }
}

/// Waits for [running] to end, whatever it ends with.
Future<void> _ended(Future<void> running) async {
  try {
    await running;
  } on Object {
    return;
  }
}
