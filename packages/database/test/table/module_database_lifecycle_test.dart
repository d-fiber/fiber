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
import 'package:flutter_test/flutter_test.dart';

import '../support/tables/notes/database.tables.g.dart';

void main() {
  tearDown(Database.dispose);

  test('initialize before the database is set up throws the typed error that names the fix', () async {
    // Act
    Future<NotesTables> initialize() => NotesTables.initialize();

    // Assert
    await expectLater(
      initialize,
      throwsA(
        isA<NotInitializedError>().having(
          (error) => error.message,
          'message',
          'Database is not initialized: await Database.initialize() first.',
        ),
      ),
    );
    expect(Database.leaseCount, 0);
  });

  test('initialize gives tables ready to use, on the clock it is given', () async {
    // Arrange
    await Database.initialize(isInMemory: true);

    // Act
    final tables = await NotesTables.initialize(clock: () => DateTime.utc(2000));
    tables.notes.insert(const NoteDraft(text: 'milk'));

    // Assert
    expect(tables.isDisposed, isFalse);
    expect(tables.notes.all.count(), 1);
    expect(tables.now(), DateTime.utc(2000));
    expect(Database.leaseCount, 1);
  });

  test('dispose releases the lease, and a second initialize gives new tables on the same rows', () async {
    // Arrange
    await Database.initialize(isInMemory: true);
    final first = await NotesTables.initialize();
    first.notes.insert(const NoteDraft(text: 'kept'));

    // Act
    await first.dispose();
    final second = await NotesTables.initialize();

    // Assert
    expect(first.isDisposed, isTrue);
    expect(second.isDisposed, isFalse);
    expect(second.notes.all.count(), 1);
    expect(Database.leaseCount, 1);
  });

  test('dispose twice does nothing more', () async {
    // Arrange
    await Database.initialize(isInMemory: true);
    final tables = await NotesTables.initialize();

    // Act
    await tables.dispose();
    await tables.dispose();

    // Assert
    expect(tables.isDisposed, isTrue);
    expect(Database.leaseCount, 0);
  });

  test('the tables of two packages are disposed on their own', () async {
    // Arrange
    await Database.initialize(isInMemory: true);
    final first = await NotesTables.initialize();
    final second = await NotesTables.initialize();

    // Act
    await first.dispose();

    // Assert
    expect(() => first.notes.all.count(), throwsA(isA<NotInitializedError>()));
    expect(second.notes.all.count(), 0);
    expect(Database.isInitialized.value, isTrue);
  });

  test('disposed tables, a released lease and an absent database throw the typed error', () async {
    // Arrange
    await Database.initialize(isInMemory: true);
    final tables = await NotesTables.initialize();
    final lease = tables.lease;

    // Act
    await tables.dispose();
    await Database.dispose();

    // Assert
    expect(
      () => tables.notes.all.count(),
      throwsA(
        isA<NotInitializedError>().having(
          (error) => error.message,
          'message',
          'NotesTables is not initialized: it was disposed; await NotesTables.initialize() for new tables.',
        ),
      ),
    );
    expect(
      () => lease.database,
      throwsA(
        isA<NotInitializedError>().having(
          (error) => error.message,
          'message',
          'DatabaseLease is not initialized: the lease was released; take a new one with Database.lease(module).',
        ),
      ),
    );
    expect(
      () => Database.lease(NotesTables.module),
      throwsA(isA<NotInitializedError>().having((error) => error.name, 'name', 'Database')),
    );
  });
}
