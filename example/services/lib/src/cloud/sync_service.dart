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

import '../../models/cloud/sync_result.dart';
import '../../models/cloud/sync_skip_reason.dart';
import '../../models/cloud/tasks_sync_skipped.dart';
import '../../models/cloud/tasks_synced.dart';
import '../../models/settings/app_preferences.dart';
import '../clock/clock_service.dart';
import '../tasks/task_service.dart';

part '../../gen/log/cloud/sync_service.g.dart';

@LogMessages(tag: 'sync')
abstract final class SyncLogs {
  @InfoLog('Sync skipped: offline.')
  void skippedOffline();

  @InfoLog('Sync skipped: metered network.')
  void skippedMetered();

  @InfoLog('Tasks synced.')
  void synced({required int tasks});
}

abstract interface class SyncService {
  Observable<DateTime?> get lastSyncedAt;

  Observable<bool> get isSyncing;

  Observable<bool> get syncOnMeteredNetwork;

  Future<SyncResult> sync();

  Future<void> setSyncOnMeteredNetwork(bool isAllowed);
}

@Service()
final class SyncServiceImpl extends ServiceImpl implements SyncService {
  final TaskService _tasks;
  final ClockService _clock;

  SyncServiceImpl({required this._tasks, required this._clock});

  final ObservableBoolean _isSyncing = ObservableBoolean();

  @override
  Observable<DateTime?> get lastSyncedAt => AppPreferences.lastSyncedAt;

  @override
  Observable<bool> get isSyncing => _isSyncing.toObservable();

  @override
  Observable<bool> get syncOnMeteredNetwork => AppPreferences.syncOnMeteredNetwork;

  @override
  Future<SyncResult> sync() async {
    if (_isSyncing.value) return skip(SyncSkipReason.alreadyRunning);
    _isSyncing.setTrue();
    try {
      return await syncWhenAllowed();
    } finally {
      _isSyncing.setFalse();
    }
  }

  @override
  Future<void> setSyncOnMeteredNetwork(bool isAllowed) => AppPreferences.syncOnMeteredNetwork.set(isAllowed);

  @override
  Future<void> dispose() => _isSyncing.close();
}

extension on SyncServiceImpl {
  Future<SyncResult> syncWhenAllowed() async {
    final network = await daemon.network.read();
    if (network == null || !network.isOnline) {
      log.sync.skippedOffline();
      return skip(SyncSkipReason.offline);
    }
    if (network.isMetered == true && !AppPreferences.syncOnMeteredNetwork.value) {
      log.sync.skippedMetered();
      return skip(SyncSkipReason.meteredNetwork);
    }
    final changed = _tasks.changedSince(AppPreferences.lastSyncedAt.value);
    final completedAt = _clock.now();
    await AppPreferences.lastSyncedAt.set(completedAt);
    log.sync.synced(tasks: changed.length);
    analytika.track(TasksSynced(changed.length));
    return SyncDone(sentTasks: changed.length, completedAt: completedAt);
  }

  SyncSkipped skip(SyncSkipReason reason) {
    analytika.track(TasksSyncSkipped(reason));
    return SyncSkipped(reason);
  }
}
