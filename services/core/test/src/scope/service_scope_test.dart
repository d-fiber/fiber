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

final class _Named extends ServiceImpl {
  final String name;
  final List<String> log;
  final bool isFailingToDispose;

  _Named({required this.name, required this.log, this.isFailingToDispose = false});

  @override
  Future<void> dispose() async {
    log.add('dispose $name');
    if (isFailingToDispose) throw StateError('$name stays open');
  }
}

final class _RecordingHooks extends ScopeHooks {
  final List<String> log;

  _RecordingHooks(this.log);

  @override
  Future<void> create(CreateServices create) async {
    log.add('hold');
    await create();
    log.add('release');
  }

  @override
  Future<void> dispose() async => log.add('hooks disposed');
}

final class _SetupFailure implements Exception {
  const _SetupFailure();
}

void main() {
  late ServiceScope scope;
  setUp(() => scope = ServiceScope());

  test('initialize fills the slots and marks the scope initialized', () async {
    // Arrange
    final slot = scope.slot<_Named>();
    final service = _Named(name: 'a', log: []);

    // Act
    await scope.initialize(() async => slot.fill(service: service, implementation: service));

    // Assert
    expect(slot.service, same(service));
    expect(scope.isInitialized.value, isTrue);
  });

  test('a second initialize while one runs completes with the first', () async {
    // Arrange
    var runs = 0;
    Future<void> create() async => runs++;

    // Act
    await Future.wait([scope.initialize(create), scope.initialize(create)]);

    // Assert
    expect(runs, 1);
  });

  test('initialize refuses a filled slot before it creates anything', () async {
    // Arrange
    scope.slot<String>().set(service: 'fake');
    var runs = 0;

    // Act
    final start = scope.initialize(() async => runs++);

    // Assert
    await expectLater(start, throwsA(isA<ServiceAlreadyRegisteredError>()));
    expect(runs, 0);
  });

  test('initialize starts again once a refused one was disposed of', () async {
    // Arrange
    final slot = scope.slot<String>()..set(service: 'fake');
    await expectLater(scope.initialize(() async {}), throwsA(isA<ServiceAlreadyRegisteredError>()));
    await scope.dispose();

    // Act
    await scope.initialize(() async => slot.set(service: 'real'));

    // Assert
    expect(slot.service, 'real');
    expect(scope.isInitialized.value, isTrue);
  });

  test('initialize starts again after one whose create threw at once', () async {
    // Arrange
    await expectLater(scope.initialize(() => throw const _SetupFailure()), throwsA(isA<_SetupFailure>()));

    // Act
    await scope.initialize(() async {});

    // Assert
    expect(scope.isInitialized.value, isTrue);
  });

  test('dispose disposes of the services the last held first, then the hooks', () async {
    // Arrange
    final log = <String>[];
    scope = ServiceScope(hooks: _RecordingHooks(log));
    final first = scope.slot<_Named>();
    final second = scope.slot<_Named>();
    final fake = scope.slot<String>();
    final a = _Named(name: 'a', log: log);
    final b = _Named(name: 'b', log: log);
    await scope.initialize(() async {
      second.fill(service: b, implementation: b);
      first.fill(service: a, implementation: a);
    });
    fake.set(service: 'fake', dispose: () => log.add('dispose fake'));

    // Act
    await scope.dispose();

    // Assert
    expect(log, ['hold', 'release', 'dispose fake', 'dispose a', 'dispose b', 'hooks disposed']);
    expect([first.isFilled, second.isFilled, fake.isFilled], [false, false, false]);
    expect(scope.isInitialized.value, isFalse);
  });

  test('dispose disposes of every service even when one throws, then throws the first error', () async {
    // Arrange
    final log = <String>[];
    final first = scope.slot<_Named>();
    final second = scope.slot<_Named>();
    final a = _Named(name: 'a', log: log);
    final b = _Named(name: 'b', log: log, isFailingToDispose: true);
    await scope.initialize(() async {
      first.fill(service: a, implementation: a);
      second.fill(service: b, implementation: b);
    });

    // Act
    final disposing = scope.dispose();

    // Assert
    await expectLater(disposing, throwsA(isA<StateError>()));
    expect(log, ['dispose b', 'dispose a']);
  });

  test('a lazy service never read is not disposed of, and its slot is emptied', () async {
    // Arrange
    final log = <String>[];
    final slot = scope.slot<_Named>();
    await scope.initialize(
      () async => slot.setLazy(
        create: () => _Named(name: 'lazy', log: log),
      ),
    );

    // Act
    await scope.dispose();

    // Assert
    expect(log, isEmpty);
    expect(slot.isFilled, isFalse);
  });

  test('a lazy service read is disposed of', () async {
    // Arrange
    final log = <String>[];
    final slot = scope.slot<_Named>();
    await scope.initialize(
      () async => slot.setLazy(
        create: () => _Named(name: 'lazy', log: log),
      ),
    );
    slot.service;

    // Act
    await scope.dispose();

    // Assert
    expect(log, ['dispose lazy']);
  });

  test('a failed initialize disposes of what it created, ends the hooks and throws', () async {
    // Arrange
    final log = <String>[];
    scope = ServiceScope(hooks: _RecordingHooks(log));
    final slot = scope.slot<_Named>();
    final a = _Named(name: 'a', log: log, isFailingToDispose: true);

    // Act
    final start = scope.initialize(() async {
      slot.fill(service: a, implementation: a);
      throw const _SetupFailure();
    });

    // Assert
    await expectLater(start, throwsA(isA<_SetupFailure>()));
    expect(log, ['hold', 'dispose a', 'hooks disposed']);
    expect(slot.isFilled, isFalse);
    expect(scope.isInitialized.value, isFalse);
  });

  test('a slot can be filled again after a dispose', () async {
    // Arrange
    final slot = scope.slot<String>()..set(service: 'first');
    await scope.dispose();

    // Act
    slot.set(service: 'second');

    // Assert
    expect(slot.service, 'second');
  });

  test('dispose waits for an initialize still running', () async {
    // Arrange
    final log = <String>[];
    final gate = Completer<void>();
    final slot = scope.slot<_Named>();
    final a = _Named(name: 'a', log: log);
    final start = scope.initialize(() async {
      await gate.future;
      slot.fill(service: a, implementation: a);
    });

    // Act
    final disposing = scope.dispose();
    gate.complete();
    await Future.wait([start, disposing]);

    // Assert
    expect(log, ['dispose a']);
    expect(slot.isFilled, isFalse);
  });

  test('dispose ignores an initialize still running that fails', () async {
    // Arrange
    final start = scope.initialize(() async => throw const _SetupFailure());

    // Act
    final disposing = scope.dispose();

    // Assert
    await expectLater(start, throwsA(isA<_SetupFailure>()));
    await expectLater(disposing, completes);
  });

  test('a second dispose while one runs gives the same future', () async {
    // Arrange
    final log = <String>[];
    final slot = scope.slot<_Named>();
    final a = _Named(name: 'a', log: log);
    await scope.initialize(() async => slot.fill(service: a, implementation: a));

    // Act
    await Future.wait([scope.dispose(), scope.dispose()]);

    // Assert
    expect(log, ['dispose a']);
  });

  test('initialize called while a dispose runs starts once it completed', () async {
    // Arrange
    final log = <String>[];
    final slot = scope.slot<_Named>();
    final a = _Named(name: 'a', log: log);
    await scope.initialize(() async => slot.fill(service: a, implementation: a));
    final disposing = scope.dispose();

    // Act
    await scope.initialize(() async {
      log.add('create');
      slot.fill(service: a, implementation: a);
    });
    await disposing;

    // Assert
    expect(log, ['dispose a', 'create']);
    expect(slot.isFilled, isTrue);
  });

  test('initialize after a failed dispose still starts', () async {
    // Arrange
    final slot = scope.slot<_Named>();
    final a = _Named(name: 'a', log: [], isFailingToDispose: true);
    await scope.initialize(() async => slot.fill(service: a, implementation: a));
    final disposing = scope.dispose();

    // Act
    final start = scope.initialize(() async {});

    // Assert
    await expectLater(disposing, throwsA(isA<StateError>()));
    await expectLater(start, completes);
  });

  group('isInitialized', () {
    test('emits false, true, then false over one initialize and dispose', () async {
      // Arrange
      final values = <bool>[];
      final subscription = scope.isInitialized.stream.listen(values.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();

      // Act
      await scope.initialize(() async {});
      await pumpEventQueue();
      await scope.dispose();
      await pumpEventQueue();

      // Assert
      expect(values, [false, true, false]);
    });

    test('stays false when a service is put in its slot by hand', () {
      // Arrange
      final slot = scope.slot<String>();

      // Act
      final isInitialized = (slot..set(service: 'fake')).isFilled && scope.isInitialized.value;

      // Assert
      expect(isInitialized, isFalse);
    });
  });
}
