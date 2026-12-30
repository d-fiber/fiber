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
import 'package:fiber_core_services/src/service/service_impl.dart'
    show disposeService, initializeService, markServiceInitialized, releaseService;
import 'package:test/test.dart';

final class _CountingService extends ServiceImpl {
  final Completer<void> gate = Completer<void>();
  final List<String> calls = [];

  _CountingService();

  @override
  Future<void> initialize() async {
    calls.add('initialize');
    await gate.future;
  }

  @override
  void dispose() => calls.add('dispose');
}

final class _ClosingService extends ServiceImpl {
  final Completer<void> gate = Completer<void>();
  final List<String> calls = [];

  _ClosingService();

  @override
  Future<void> initialize() async => calls.add('initialize');

  @override
  Future<void> dispose() async {
    calls.add('dispose');
    await gate.future;
  }
}

final class _ConstService extends ServiceImpl {
  const _ConstService();
}

final class _FailingService extends ServiceImpl {
  @override
  Future<void> initialize() async => throw StateError('no key');

  @override
  Future<void> dispose() async => throw StateError('still open');
}

void main() {
  test('a service is not initialized before its initialize ran', () {
    // Arrange
    final service = _CountingService();

    // Act
    final isInitialized = service.isInitialized.value;

    // Assert
    expect(isInitialized, isFalse);
  });

  test('initialize runs once, a second call joining the first', () async {
    // Arrange
    final service = _CountingService();

    // Act
    final first = initializeService(service);
    final second = initializeService(service);
    service.gate.complete();
    await Future.wait([first, second]);
    await initializeService(service);

    // Assert
    expect(service.calls, ['initialize']);
    expect(service.isInitialized.value, isTrue);
  });

  test('a constant service has a state of its own', () async {
    // Arrange
    const service = _ConstService();

    // Act
    await initializeService(service);

    // Assert
    expect(service.isInitialized.value, isTrue);
  });

  test('dispose waits for initialize, turns it false, then disposes', () async {
    // Arrange
    final service = _CountingService();
    final initializing = initializeService(service);

    // Act
    final disposing = disposeService(service);
    service.gate.complete();
    await Future.wait([initializing, disposing]);

    // Assert
    expect(service.calls, ['initialize', 'dispose']);
    expect(service.isInitialized.value, isFalse);
  });

  test('a second dispose while one runs joins it', () async {
    // Arrange
    final service = _CountingService();
    service.gate.complete();
    await initializeService(service);

    // Act
    await Future.wait([disposeService(service), disposeService(service)]);

    // Assert
    expect(service.calls, ['initialize', 'dispose']);
  });

  test('initialize after dispose runs again', () async {
    // Arrange
    final service = _CountingService();
    service.gate.complete();
    await initializeService(service);
    final disposing = disposeService(service);

    // Act
    await initializeService(service);
    await disposing;

    // Assert
    expect(service.calls, ['initialize', 'dispose', 'initialize']);
    expect(service.isInitialized.value, isTrue);
  });

  test('a failed initialize throws and leaves the service not initialized', () async {
    // Arrange
    final service = _FailingService();

    // Act
    final initializing = initializeService(service);

    // Assert
    await expectLater(initializing, throwsA(isA<StateError>()));
    expect(service.isInitialized.value, isFalse);
  });

  test('a failed dispose throws its error', () async {
    // Arrange
    final service = _FailingService();

    // Act
    final disposing = disposeService(service);

    // Assert
    await expectLater(disposing, throwsA(isA<StateError>()));
  });

  test('the base initialize and dispose do nothing', () async {
    // Arrange
    const service = _ConstService();

    // Act
    final initializing = service.initialize();
    final disposing = service.dispose();

    // Assert
    await expectLater(initializing, completes);
    expect(disposing, isNull);
  });

  group('a service filled without its initialize', () {
    test('is initialized at once, and its initialize does not run', () {
      // Arrange
      final service = _CountingService();

      // Act
      markServiceInitialized(service);

      // Assert
      expect(service.isInitialized.value, isTrue);
      expect(service.calls, isEmpty);
    });

    test('is disposed of at once by a synchronous dispose, with nothing to await', () {
      // Arrange
      final service = _CountingService();
      markServiceInitialized(service);

      // Act
      final disposing = releaseService(service);

      // Assert
      expect(disposing, isNull);
      expect(service.calls, ['dispose']);
      expect(service.isInitialized.value, isFalse);
    });

    test('tells an observer made before it of both changes', () async {
      // Arrange
      final service = _CountingService();
      final changes = <bool>[];
      final subscription = service.isInitialized.stream.listen(changes.add);
      addTearDown(subscription.cancel);

      // Act
      markServiceInitialized(service);
      await releaseService(service);
      await pumpEventQueue();

      // Assert
      expect(changes, containsAllInOrder([true, false]));
    });

    test('gives back an asynchronous dispose, which a later initialize waits for', () async {
      // Arrange
      final service = _ClosingService();
      markServiceInitialized(service);
      final disposing = releaseService(service);

      // Act
      final initializing = initializeService(service);
      await pumpEventQueue();
      final callsWhileDisposing = [...service.calls];
      service.gate.complete();
      await disposing;
      await initializing;

      // Assert
      expect(disposing, isA<Future<void>>());
      expect(callsWhileDisposing, ['dispose']);
      expect(service.calls, ['dispose', 'initialize']);
      expect(service.isInitialized.value, isTrue);
    });

    test('joins an initialize still under way', () async {
      // Arrange
      final service = _CountingService();
      final initializing = initializeService(service);

      // Act
      markServiceInitialized(service);
      final isInitializedBefore = service.isInitialized.value;
      service.gate.complete();
      await initializing;

      // Assert
      expect(isInitializedBefore, isFalse);
      expect(service.calls, ['initialize']);
      expect(service.isInitialized.value, isTrue);
    });

    test('waits for an initialize still under way before its dispose', () async {
      // Arrange
      final service = _CountingService();
      unawaited(initializeService(service));

      // Act
      final disposing = releaseService(service);
      service.gate.complete();
      await disposing;

      // Assert
      expect(service.calls, ['initialize', 'dispose']);
      expect(service.isInitialized.value, isFalse);
    });

    test('throws the error of its asynchronous dispose, and can start again after', () async {
      // Arrange
      final service = _FailingService();
      markServiceInitialized(service);

      // Act
      final disposing = releaseService(service);

      // Assert
      await expectLater(disposing, throwsStateError);
      await pumpEventQueue();
      markServiceInitialized(service);
      expect(service.isInitialized.value, isTrue);
    });
  });
}
