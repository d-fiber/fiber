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

import 'dart:math';

import 'package:fiber_database/fiber_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' hide Database;

import '../../support/scenario_support.dart';
import '../../support/test_module.dart';

void main() {
  late LeaseTracker leases;

  setUp(() => leases = LeaseTracker());

  tearDown(() => leases.release());

  test('a lease released twice never releases the lease of another', () async {
    // Arrange
    final cart = await leases.lease(
      module: TestModule(name: 'cart', migrations: const []),
      database: sqlite3.openInMemory(),
    );
    final notes = await leases.lease(
      module: TestModule(name: 'notes', migrations: const []),
    );

    // Act
    cart
      ..release()
      ..release()
      ..release();

    // Assert
    expect(Database.leaseCount, 1);
    expect(notes.database.select('SELECT 1'), hasLength(1));
  });

  test('two leases of one module run its migrations once', () async {
    // Arrange
    final step = CountedMigration('CREATE TABLE cart_items (id INTEGER)');
    final first = await leases.lease(
      module: TestModule(name: 'cart', migrations: [step.step]),
      database: sqlite3.openInMemory(),
    );

    // Act
    await leases.lease(
      module: TestModule(name: 'cart', migrations: [step.step]),
    );

    // Assert
    expect(step.runs, 1);
    expect(Database.leaseCount, 2);
    expect(hasTable(database: first.database, name: 'cart_items'), isTrue);
  });

  test('releasing one of two leases of a module keeps the file', () async {
    // Arrange
    final first = await leases.lease(
      module: TestModule(name: 'cart', migrations: const []),
      database: sqlite3.openInMemory(),
    );
    final second = await leases.lease(
      module: TestModule(name: 'cart', migrations: const []),
    );

    // Act
    first.release();

    // Assert
    expect(Database.isInitialized.value, isTrue);
    expect(second.database.select('SELECT 1'), hasLength(1));
  });

  test('the leases released in any order leave the file open until it is disposed', () async {
    // Arrange
    final database = sqlite3.openInMemory();
    final taken = [
      for (var index = 0; index < 10; index++)
        await leases.lease(
          module: TestModule(name: 'module_$index', migrations: const []),
          database: database,
        ),
    ]..shuffle(Random(7));

    // Act
    for (final lease in taken) {
      lease.release();
    }
    final isOpenAfterLast = Database.isInitialized.value;
    await Database.dispose();

    // Assert
    expect(isOpenAfterLast, isTrue);
    expect(Database.isInitialized.value, isFalse);
  });

  test('a released lease keeps refusing after the file opens again', () async {
    // Arrange
    final old = await leases.lease(
      module: TestModule(name: 'cart', migrations: const []),
      database: sqlite3.openInMemory(),
    );
    old.release();
    await leases.reset();
    await leases.lease(
      module: TestModule(name: 'cart', migrations: const []),
      database: sqlite3.openInMemory(),
    );

    // Act
    void read() => old.database;

    // Assert
    expect(read, throwsA(isA<NotInitializedError>()));
  });

  test('a thousand random openings and releases keep the count', () async {
    // Arrange
    final random = Random(42);
    final held = <DatabaseLease>[];
    var mismatches = 0;

    // Act
    for (var step = 0; step < 1000; step++) {
      if (held.isEmpty || random.nextBool()) {
        held.add(
          await leases.lease(
            module: TestModule(name: 'module_${random.nextInt(5)}', migrations: const []),
            database: held.isEmpty ? sqlite3.openInMemory() : null,
          ),
        );
      } else {
        held.removeAt(random.nextInt(held.length)).release();
      }
      if (Database.leaseCount != held.length || !Database.isInitialized.value) {
        mismatches++;
      }
    }
    held.forEach(leases.track);

    // Assert
    expect(mismatches, 0);
  });

  test('openings racing with releases never see a closed file', () async {
    // Arrange
    final first = await leases.lease(
      module: TestModule(name: 'cart', migrations: const []),
      database: sqlite3.openInMemory(),
    );
    final openings = [
      for (var index = 0; index < 20; index++)
        leases.lease(
          module: TestModule(name: 'module_$index', migrations: const []),
        ),
    ];

    // Act
    first.release();
    final taken = await Future.wait(openings);
    taken.forEach(leases.track);

    // Assert
    expect(Database.leaseCount, 20);
    for (final lease in taken) {
      expect(lease.database.select('SELECT 1'), hasLength(1));
    }
  });

  test('the database stays open after its last lease, for the next one', () async {
    // Arrange
    await leases.initialize();
    final lease = Database.lease(TestModule(name: 'cart', migrations: const []));

    // Act
    lease.release();
    final next = leases.track(Database.lease(TestModule(name: 'notes', migrations: const [])));

    // Assert
    expect(Database.isInitialized.value, isTrue);
    expect(next.database.select('SELECT 1'), hasLength(1));
  });
}
