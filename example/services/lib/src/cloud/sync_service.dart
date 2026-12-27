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

import '../../gen/events/events.g.dart';
import '../../models/cloud/sync_result.dart';
import '../../models/cloud/sync_skip_reason.dart';
import '../clock/clock_service.dart';
import '../tasks/task_service.dart';

part '../../gen/analytika/cloud/sync_service.g.dart';
part '../../gen/log/cloud/sync_service.g.dart';

final PreferenceBoolean _isMeteredSyncAllowed = PreferenceBoolean(key: 'sync_on_metered_network');
final PreferenceDateTimeOrNull _lastSyncedAt = PreferenceDateTimeOrNull('last_synced_at');

@Log(tag: 'sync')
abstract final class SyncLogs {
  @InfoLog('Sync skipped: offline.')
  void skippedOffline();

  @InfoLog('Sync skipped: metered network.')
  void skippedMetered();

  @InfoLog('Tasks synced.')
  void synced({required int tasks});
}

@Analytics(tag: 'sync')
abstract final class SyncAnalytics {
  @Track()
  void skipped({required SyncSkipReason reason});

  @Track()
  void done({required int sentTasks});
}

/// Sends the tasks changed since the last sync, when the network allows it.
abstract interface class SyncService {
  /// When the last sync completed, in UTC, or null before the first one.
  Observable<DateTime?> get lastSyncedAt;

  /// Whether a sync is running now.
  Observable<bool> get isSyncing;

  /// How many changes of the tasks wait for the next sync.
  Observable<int> get pendingChanges;

  /// Whether a sync may run on a metered network, kept between two launches.
  Observable<bool> get isMeteredSyncAllowed;

  /// Sends the changed tasks, or tells why it skipped them.
  Future<SyncResult> sync();

  /// Allows or forbids a sync on a metered network, as [isMeteredSyncAllowed] reads.
  Future<void> setMeteredSyncAllowed(bool isAllowed);
}

@Service()
final class SyncServiceImpl extends ServiceImpl implements SyncService {
  final ClockService _clock;
  final TaskService _task;

  SyncServiceImpl({required this._clock, required this._task});

  final ObservableBoolean _isSyncing = ObservableBoolean();
  final ObservableInt _pendingChanges = ObservableInt(value: 0);

  @override
  Observable<DateTime?> get lastSyncedAt => _lastSyncedAt.observable();

  @override
  Observable<bool> get isSyncing => _isSyncing.observable();

  @override
  Observable<int> get pendingChanges => _pendingChanges.observable();

  @override
  Observable<bool> get isMeteredSyncAllowed => _isMeteredSyncAllowed.observable();

  @override
  Future<SyncResult> sync() async {
    if (readIsSyncing()) return skip(SyncSkipReason.alreadyRunning);
    _isSyncing.set(true);
    try {
      return await syncWhenAllowed();
    } finally {
      _isSyncing.set(false);
    }
  }

  @override
  Future<void> setMeteredSyncAllowed(bool isAllowed) => saveIsMeteredSyncAllowed(isAllowed);

  @override
  Future<void> initialize() async => listenToTaskChanged();
}

extension on SyncServiceImpl {
  bool readIsSyncing() => _isSyncing.value;

  SyncSkipped skip(SyncSkipReason reason) {
    analytika.sync.skipped(reason: reason);
    return SyncSkipped(reason);
  }

  Future<SyncResult> syncWhenAllowed() async {
    final network = await daemon.network.read();
    if (network == null || !network.isOnline) {
      log.sync.skippedOffline();
      return skip(SyncSkipReason.offline);
    }
    if (network.isMetered == true && !_isMeteredSyncAllowed.value) {
      log.sync.skippedMetered();
      return skip(SyncSkipReason.meteredNetwork);
    }
    final changed = _task.changedSince(_lastSyncedAt.value);
    final completedAt = _clock.now();
    await _lastSyncedAt.set(completedAt);
    _pendingChanges.value = 0;
    log.sync.synced(tasks: changed.length);
    analytika.sync.done(sentTasks: changed.length);
    return SyncDone(sentTasks: changed.length, completedAt: completedAt);
  }

  Future<bool> saveIsMeteredSyncAllowed(bool isAllowed) => _isMeteredSyncAllowed.set(isAllowed);

  void listenToTaskChanged() => events.tasks.taskChanged.listen((_) => _pendingChanges.increment());
}
