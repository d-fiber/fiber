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

import 'package:fiber_analytika/gen/database/tables.g.dart';
import 'package:fiber_analytika/src/dao/analytika_dao.dart';
import 'package:fiber_analytika/src/dao/context_dao.dart';
import 'package:fiber_analytika/src/dao/event_dao.dart';
import 'package:fiber_analytika/src/dao/insight_dao.dart';
import 'package:fiber_analytika/src/dao/interaction_dao.dart';
import 'package:fiber_analytika/src/dao/purge_dao.dart';
import 'package:fiber_analytika/src/dao/run_dao.dart';
import 'package:fiber_analytika/src/dao/session_dao.dart';
import 'package:fiber_analytika/src/dao/setting_dao.dart';
import 'package:fiber_analytika/src/dao/visit_dao.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_observable/fiber_observable.dart';

/// Every DAO of the analytics, over one lease of their tables.
///
/// The analytics await [initialize] once `Database.initialize()` completed,
/// read and write through its DAOs while they run, and [dispose] it when they
/// stop. Each DAO prepares its hand-written statements at their first use,
/// so the setup costs only the lease and the migrations the module is
/// missing.
///
/// ```dart
/// await Database.initialize();
/// final daos = await AnalytikaDaos.initialize();
/// daos.transaction(() {
///   daos.settings.key(AnalytikaSetting.sessionCount).save('1');
/// });
/// await daos.dispose();
/// ```
final class AnalytikaDaos {
  final AnalytikaTables _tables;
  bool _isDisposed = false;

  /// The settings and the days of use.
  late final SettingDao settings = SettingDao(_tables);

  /// The setups of the device.
  late final ContextDao contexts = ContextDao(_tables);

  /// The sessions.
  late final SessionDao sessions = SessionDao(_tables);

  /// The visits of screens, their scrolls and their sections.
  late final VisitDao visits = VisitDao(_tables);

  /// The interactions.
  late final InteractionDao interactions = InteractionDao(_tables);

  /// The custom events.
  late final EventDao events = EventDao(_tables);

  /// The heatmaps, the adoption, the replays and the totals of the screens.
  late final InsightDao insights = InsightDao(_tables);

  /// The runs and their changes.
  late final RunDao runs = RunDao(_tables);

  /// The purge of the retention and the clearing of the sessions.
  late final PurgeDao purge = PurgeDao(_tables, contexts: contexts, insights: insights);

  AnalytikaDaos._(this._tables);

  /// The DAOs of the analytics, once their tables are up to date.
  ///
  /// Call it once `Database.initialize()` completed; it throws what the
  /// tables throw when the file cannot be read. Each call returns DAOs of
  /// their own, over a lease of their own. A test passes the [tables] it
  /// also writes to directly, and they are disposed with the DAOs:
  ///
  /// ```dart
  /// await Database.initialize(isInMemory: true);
  /// final daos = await AnalytikaDaos.initialize();
  ///
  /// final tables = await AnalytikaTables.initialize();
  /// final sharing = await AnalytikaDaos.initialize(tables: tables);
  /// ```
  static Future<AnalytikaDaos> initialize({AnalytikaTables? tables}) async =>
      AnalytikaDaos._(tables ?? await AnalytikaTables.initialize());

  /// `true` once [dispose] was called: every read and write throws a
  /// `NotInitializedError` from then on.
  bool get isDisposed => _isDisposed;

  /// Runs [write] in one transaction, so that the rows it writes are one
  /// commit, and returns what it returns.
  ///
  /// A transaction a DAO starts inside it is a savepoint of this one.
  T transaction<T>(T Function() write) {
    if (_isDisposed) {
      throw NotInitializedError(
        name: 'AnalytikaDaos',
        remedy: 'it was disposed; await AnalytikaDaos.initialize() for new DAOs',
      );
    }
    return _tables.transaction(write);
  }

  /// Releases the statements of every DAO, then the lease of the tables.
  /// A second call does nothing.
  ///
  /// Await [initialize] again for new DAOs.
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    try {
      for (final dao in <AnalytikaDao>[
        settings,
        contexts,
        sessions,
        visits,
        interactions,
        events,
        insights,
        runs,
        purge,
      ]) {
        dao.dispose();
      }
    } finally {
      await _tables.dispose();
    }
  }
}
