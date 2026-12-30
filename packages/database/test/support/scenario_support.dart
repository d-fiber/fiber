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

import 'dart:io';
import 'dart:typed_data';

import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_database/src/database/open/encrypted_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart' show CommonDatabase;

/// A temporary folder holding one encrypted database file and its key
/// store, deleted with every file in it by [delete].
final class DatabaseFolder {
  /// The folder on disk.
  final Directory directory;

  /// The key store of the file, empty until the first opening.
  final MemoryKeyStore keys = MemoryKeyStore();

  /// A new empty folder whose name starts with [prefix].
  DatabaseFolder([String prefix = 'database_scenario']) : directory = Directory.systemTemp.createTempSync(prefix);

  /// The database file, which does not exist before the first opening.
  File get file => File('${directory.path}/${Database.fileName}');

  /// The write-ahead log of [file].
  File get wal => File('${file.path}-wal');

  /// The bytes of [file] now.
  Uint8List get bytes => file.readAsBytesSync();

  /// [file] opened with the key of [keys], as `DatabaseHost` opens it.
  Future<CommonDatabase> connect() => connectEncryptedDatabase(file: file, keys: keys);

  /// Opens [file], runs [change] on it, folds the log into the file, and
  /// closes it.
  Future<void> write(void Function(CommonDatabase database) change) async {
    final database = await connect();
    try {
      change(database);
      database.execute('PRAGMA wal_checkpoint(TRUNCATE)');
    } finally {
      database.close();
    }
  }

  /// Deletes this folder, after giving back the rights a test removed.
  void delete() {
    Process.runSync('chmod', ['-R', 'u+rwx', directory.path]);
    directory.deleteSync(recursive: true);
  }
}

/// The leases a test takes, released together in its tear-down.
final class LeaseTracker {
  final List<DatabaseLease> _leases = [];

  /// A tracker that holds no lease yet.
  LeaseTracker();

  /// Whether [initialize] set the database up.
  Observable<bool> get isInitialized => Database.isInitialized;

  /// Keeps [lease] to release it in [release], and gives it back.
  DatabaseLease track(DatabaseLease lease) {
    _leases.add(lease);
    return lease;
  }

  /// Sets the database up: on [database], or on the file of
  /// the app with [keys], or on a new database in memory when neither is
  /// given; does nothing once it is set up.
  Future<void> initialize({CommonDatabase? database, DatabaseKeyStore? keys}) => Database.initialize(
    isInMemory: database == null && keys == null,
    database: database,
    keys: keys ?? MemoryKeyStore(),
  );

  /// Sets the database up as [initialize] does, takes the lease of
  /// [module], and keeps it.
  Future<DatabaseLease> lease({
    required DatabaseModule module,
    CommonDatabase? database,
    DatabaseKeyStore? keys,
  }) async {
    await initialize(database: database, keys: keys);
    return track(Database.lease(module));
  }

  /// Releases every lease kept, then disposes of the database, so that the
  /// next setup opens it again.
  Future<void> reset() async {
    for (final lease in _leases) {
      lease.release();
    }
    _leases.clear();
    await Database.dispose();
  }

  /// Releases every lease kept, checks that none is left, then disposes of
  /// the database.
  Future<void> release() async {
    for (final lease in _leases) {
      lease.release();
    }
    _leases.clear();
    final left = Database.leaseCount;
    await Database.dispose();
    expect(left, 0, reason: 'a lease was not released');
  }
}

bool hasTable({required CommonDatabase database, required String name}) =>
    database.select("SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?", [name]).isNotEmpty;

/// The number of rows of the table [table] of [database].
int countRows({required CommonDatabase database, required String table}) =>
    database.select('SELECT count(*) AS total FROM $table').single['total'] as int;

/// Whether [haystack] holds the bytes of [needle] in a row.
bool containsBytes({required Uint8List haystack, required List<int> needle}) {
  final last = haystack.length - needle.length;
  for (var start = 0; start <= last; start++) {
    var index = 0;
    while (index < needle.length && haystack[start + index] == needle[index]) {
      index++;
    }
    if (index == needle.length) return true;
  }
  return false;
}
