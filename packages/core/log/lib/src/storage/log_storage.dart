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
import 'package:fiber_log/gen/database/tables.g.dart';
import 'package:fiber_log/src/storage/dao/context_dao.dart';
import 'package:fiber_log/src/storage/dao/entry_dao.dart';
import 'package:fiber_log/src/storage/dao/run_dao.dart';
import 'package:fiber_observable/fiber_observable.dart';

/// The tables of the logs in the encrypted database of the app, with the
/// object that writes and reads each of them: one per process.
///
/// Logan initializes it when it starts, and disposes of it when it is
/// disposed. The tables `logan_runs`, `logan_contexts` and `logan_entries`
/// live beside the tables of the other packages, and are brought up to
/// date by [initialize], so the logs a device already holds read back as
/// they were written.
///
/// ```dart
/// await LogStorage.initialize();
/// final latest = LogStorage.entries.all.get(limit: 100);
/// await LogStorage.dispose();
/// ```
final class LogStorage {
  static final ObservableBoolean _isInitialized = ObservableBoolean();
  static _Daos? _daos;
  static Future<void>? _initializing;
  static Future<void>? _disposing;

  /// Whether the tables are set up: `true` once [initialize] completes,
  /// `false` again after [dispose].
  ///
  /// ```dart
  /// LogStorage.isInitialized.value; // false
  /// await LogStorage.initialize();
  /// LogStorage.isInitialized.value; // true
  /// ```
  static final Observable<bool> isInitialized = _isInitialized.observable();

  const LogStorage._();

  /// The runs, one per launch of the app.
  static RunDao get runs => _require().runs;

  /// The contexts the entries were written in.
  static ContextDao get contexts => _require().contexts;

  /// The entries.
  static EntryDao get entries => _require().entries;

  /// Sets the tables up, creating or upgrading them first: [isInitialized]
  /// turns `true` once it completes.
  ///
  /// It sets the database of the app up with `Database.initialize()` when
  /// the app did not do it before, so a test sets up the database it wants
  /// first, such as `Database.initialize(isInMemory: true)`. A call while
  /// it runs shares the same setup, and a call after it completed returns
  /// at once. Throws what the database throws when it cannot be set up,
  /// such as a file whose key is lost; a later call tries again.
  static Future<void> initialize() => _initializing ??= _setUp();

  /// Runs [action] all or nothing: when it throws, none of its writes
  /// stays.
  ///
  /// ```dart
  /// final deleted = LogStorage.transaction(() {
  ///   final count = LogStorage.entries.all.delete();
  ///   LogStorage.runs.empty(keep: current).delete();
  ///   return count;
  /// });
  /// ```
  static R transaction<R>(R Function() action) => _require().tables.transaction(action);

  /// Releases the tables; the database stays open for the other packages
  /// until `Database.dispose()`. [initialize] sets them up again. It waits
  /// for an [initialize] still running, and does nothing before
  /// [initialize].
  static Future<void> dispose() => _disposing ??= _tearDown().whenComplete(() => _disposing = null);

  static _Daos _require() => _daos ?? (throw NotInitializedError(name: 'LogStorage'));

  static Future<void> _setUp() async {
    final disposing = _disposing;
    if (disposing != null) {
      await disposing;
    }
    try {
      await Database.initialize();
      _daos = _Daos(await LoganTables.initialize());
      _isInitialized.value = true;
    } on Object {
      _initializing = null;
      rethrow;
    }
  }

  static Future<void> _tearDown() async {
    final initializing = _initializing;
    _initializing = null;
    if (_daos == null && initializing != null) {
      await initializing.catchError((Object _) {});
    }
    final daos = _daos;
    _daos = null;
    _isInitialized.value = false;
    await daos?.tables.dispose();
  }
}

/// The objects that write and read each table of [tables].
final class _Daos {
  final LoganTables tables;
  final RunDao runs;
  final ContextDao contexts;
  final EntryDao entries;

  _Daos(this.tables) : runs = RunDao(tables), contexts = ContextDao(tables), entries = EntryDao(tables);
}
