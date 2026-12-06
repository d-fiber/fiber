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

import 'package:fiber_services/fiber_services.dart';

import '../clock/clock_service.dart';
import '../settings/app_preferences.dart';
import '../tasks/task_service.dart';
import 'sync_result.dart';
import 'sync_service.dart';
import 'sync_skip_reason.dart';
import 'tasks_sync_skipped.dart';
import 'tasks_synced.dart';

/// The [SyncService] that reads the network of the device through
/// `daemon` before each sync.
///
/// The example has no server: a sync counts the tasks changed since the
/// previous one, as a real one would send them, then keeps the time it
/// completed in [AppPreferences.lastSyncedAt].
@Service()
final class SyncServiceImpl extends ServiceImpl implements SyncService {
  static const LogTag _tag = LogTag('sync');
  final TaskService _tasks;
  final ClockService _clock;
  final ObservableBoolean _isSyncing = ObservableBoolean();

  /// A service that sends the tasks of `tasks` and dates the syncs with
  /// `clock`.
  SyncServiceImpl({required this._tasks, required this._clock});

  @override
  Observable<DateTime?> get lastSyncedAt => AppPreferences.lastSyncedAt;

  @override
  Observable<bool> get isSyncing => _isSyncing.asObservable();

  @override
  Observable<bool> get syncOnMeteredNetwork =>
      AppPreferences.syncOnMeteredNetwork;

  @override
  Future<SyncResult> sync() async {
    if (_isSyncing.value) return _skip(SyncSkipReason.alreadyRunning);
    _isSyncing.setTrue();
    try {
      return await _syncWhenAllowed();
    } finally {
      _isSyncing.setFalse();
    }
  }

  @override
  Future<void> setSyncOnMeteredNetwork(bool isAllowed) =>
      AppPreferences.syncOnMeteredNetwork.set(isAllowed);

  /// Closes the state of the running sync.
  @override
  Future<void> dispose() => _isSyncing.close();

  Future<SyncResult> _syncWhenAllowed() async {
    final network = await daemon.network.read();
    if (network == null || !network.isOnline) {
      logan.info(message: 'Sync skipped: offline.', tag: _tag);
      return _skip(SyncSkipReason.offline);
    }
    if (network.isMetered == true &&
        !AppPreferences.syncOnMeteredNetwork.value) {
      logan.info(message: 'Sync skipped: metered network.', tag: _tag);
      return _skip(SyncSkipReason.meteredNetwork);
    }
    final changed = _tasks.changedSince(AppPreferences.lastSyncedAt.value);
    final completedAt = _clock.now();
    await AppPreferences.lastSyncedAt.set(completedAt);
    logan.info(
      message: 'Tasks synced.',
      tag: _tag,
      data: {'tasks': changed.length},
    );
    analytika.track(TasksSynced(changed.length));
    return SyncDone(sentTasks: changed.length, completedAt: completedAt);
  }

  /// The result of a sync skipped for [reason], recorded in the analytics
  /// so that the skips the users meet are counted.
  SyncSkipped _skip(SyncSkipReason reason) {
    analytika.track(TasksSyncSkipped(reason));
    return SyncSkipped(reason);
  }
}
