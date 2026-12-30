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

import 'package:fiber_core_services/fiber_core_services.dart';
import 'package:fiber_core_services/generated.dart';
import 'package:test/test.dart';

abstract interface class _Clock {}

final class _ClockImpl extends ServiceImpl implements _Clock {
  final List<String> calls = [];

  _ClockImpl();

  @override
  Future<void> initialize() async => calls.add('initialize');

  @override
  void dispose() => calls.add('dispose');
}

final class _TimedClock implements _Clock {
  final _ClockImpl inner;

  const _TimedClock(this.inner);
}

final class _BrokenClock extends ServiceImpl implements _Clock {
  @override
  Future<void> initialize() async => throw StateError('no time');
}

void main() {
  late ServiceScope scope;
  setUp(() => scope = ServiceScope());

  test('a slot gives back the service it was set with', () {
    // Arrange
    final slot = scope.slot<_Clock>();
    final clock = _ClockImpl();

    // Act
    slot.set(service: clock);

    // Assert
    expect(slot.service, same(clock));
    expect(slot.isFilled, isTrue);
    expect(clock.calls, isEmpty);
  });

  test('reading an empty slot throws a NotInitializedError naming the type and the remedy', () {
    // Arrange
    final slot = ServiceScope(remedy: 'await FiberServices.initialize() first').slot<_Clock>();

    // Act
    _Clock read() => slot.service;

    // Assert
    expect(
      read,
      throwsA(
        isA<NotInitializedError>()
            .having((error) => error.message, 'message', contains('_Clock'))
            .having((error) => error.message, 'message', contains('await FiberServices.initialize() first')),
      ),
    );
  });

  test('setting a filled slot throws', () {
    // Arrange
    final slot = scope.slot<_Clock>()..set(service: _ClockImpl());

    // Act
    void setAgain() => slot.set(service: _ClockImpl());

    // Assert
    expect(setAgain, throwsA(isA<ServiceAlreadyRegisteredError>()));
  });

  test('fill holds the service and marks its class initialized at once, running no initialize', () {
    // Arrange
    final slot = scope.slot<_Clock>();
    final clock = _ClockImpl();

    // Act
    slot.fill(service: _TimedClock(clock), implementation: clock);

    // Assert
    expect(slot.service, isA<_TimedClock>());
    expect(clock.isInitialized.value, isTrue);
    expect(clock.calls, isEmpty);
  });

  test('the dispose of a filled class runs with the scope', () async {
    // Arrange
    final clock = _ClockImpl();
    final slot = scope.slot<_Clock>();
    await scope.initialize(() async => slot.fill(service: clock, implementation: clock));

    // Act
    await scope.dispose();

    // Assert
    expect(clock.calls, ['dispose']);
    expect(clock.isInitialized.value, isFalse);
    expect(slot.isFilled, isFalse);
  });

  test('start initializes the class through its timing, then holds the service', () async {
    // Arrange
    final slot = scope.slot<_Clock>();
    final clock = _ClockImpl();
    final timed = <String>[];

    // Act
    await slot.start(
      service: clock,
      implementation: clock,
      timing: (initialize) async {
        timed.add('before');
        await initialize();
        timed.add('after');
      },
    );

    // Assert
    expect(slot.service, same(clock));
    expect(timed, ['before', 'after']);
    expect(clock.calls, ['initialize']);
  });

  test('a start whose initialize throws leaves the slot empty', () async {
    // Arrange
    final slot = scope.slot<_Clock>();
    final clock = _BrokenClock();

    // Act
    final start = slot.start(service: clock, implementation: clock);

    // Assert
    await expectLater(start, throwsA(isA<StateError>()));
    expect(slot.isFilled, isFalse);
  });

  test('a start into a slot filled meanwhile throws', () async {
    // Arrange
    final slot = scope.slot<_Clock>();
    final clock = _ClockImpl();

    // Act
    final start = slot.start(service: clock, implementation: clock);
    slot.set(service: _ClockImpl());

    // Assert
    await expectLater(start, throwsA(isA<ServiceAlreadyRegisteredError>()));
  });

  test('a lazy service is created once, on its first read, wrapped', () async {
    // Arrange
    var creations = 0;
    final slot = scope.slot<_Clock>()
      ..setLazy(
        create: () {
          creations++;
          return _ClockImpl();
        },
        wrap: _TimedClock.new,
      );

    // Act
    final first = slot.service;
    final second = slot.service;
    await pumpEventQueue();

    // Assert
    expect(second, same(first));
    expect(first, isA<_TimedClock>());
    expect((first as _TimedClock).inner.isInitialized.value, isTrue);
    expect(creations, 1);
  });

  test('a lazy service without a wrap is read as its class', () {
    // Arrange
    final slot = scope.slot<_Clock>()..setLazy(create: _ClockImpl.new);

    // Act
    final clock = slot.service;

    // Assert
    expect(clock, isA<_ClockImpl>());
  });

  test('a lazy service that needs itself throws instead of looping', () {
    // Arrange
    late final ServiceSlot<_Clock> slot;
    slot = scope.slot<_Clock>()..setLazy(create: () => slot.service as _ClockImpl);

    // Act
    _Clock read() => slot.service;

    // Assert
    expect(read, throwsA(isA<ServiceCycleError>()));
  });
}
