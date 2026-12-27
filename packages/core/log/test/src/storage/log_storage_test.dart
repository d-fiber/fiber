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

import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() async {
    await Database.initialize(isInMemory: true);
    addTearDown(Database.dispose);
    addTearDown(LogStorage.dispose);
  });

  test('isInitialized is false until initialize completes and again after dispose', () async {
    // Arrange
    final isInitializedBefore = LogStorage.isInitialized.value;

    // Act
    await LogStorage.initialize();
    final isInitializedAfter = LogStorage.isInitialized.value;
    await LogStorage.dispose();

    // Assert
    expect(isInitializedBefore, isFalse);
    expect(isInitializedAfter, isTrue);
    expect(LogStorage.isInitialized.value, isFalse);
  });

  test('a read before initialize throws a NotInitializedError naming LogStorage', () {
    // Arrange
    final isNamed = isA<NotInitializedError>().having((error) => error.name, 'name', 'LogStorage');

    // Act
    int count() => LogStorage.contexts.all.count();

    // Assert
    expect(count, throwsA(isNamed));
  });

  test('initialize twice at once sets the tables up once', () async {
    // Arrange
    final first = LogStorage.initialize();

    // Act
    final second = LogStorage.initialize();
    await Future.wait([first, second]);

    // Assert
    expect(Database.leaseCount, 1);
  });

  test('dispose while initialize runs waits for it, then releases the tables', () async {
    // Arrange
    final initializing = LogStorage.initialize();

    // Act
    await LogStorage.dispose();
    await initializing;

    // Assert
    expect(LogStorage.isInitialized.value, isFalse);
    expect(Database.leaseCount, 0);
  });

  test('dispose before initialize does nothing', () async {
    // Arrange
    final leasesBefore = Database.leaseCount;

    // Act
    await LogStorage.dispose();

    // Assert
    expect(leasesBefore, 0);
    expect(LogStorage.isInitialized.value, isFalse);
  });

  test('dispose releases the lease and leaves the database open', () async {
    // Arrange
    await LogStorage.initialize();

    // Act
    await LogStorage.dispose();

    // Assert
    expect(Database.leaseCount, 0);
    expect(Database.isInitialized.value, isTrue);
  });

  test('initialize after dispose sets the tables up again', () async {
    // Arrange
    await LogStorage.initialize();
    await LogStorage.dispose();

    // Act
    await LogStorage.initialize();

    // Assert
    expect(LogStorage.isInitialized.value, isTrue);
    expect(LogStorage.contexts.all.count(), 0);
  });
}
