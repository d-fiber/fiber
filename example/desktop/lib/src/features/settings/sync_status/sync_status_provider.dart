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

import 'package:fiber_app/desktop.dart';
import 'package:services/services.dart';

import '../../../../gen/app/strings.g.dart';

part '../../../../gen/log/settings/sync_status/sync_status_provider.g.dart';

enum SyncStatusAction {
  syncNow(AnalytikaId('sync_now')),
  retryFailed(AnalytikaId('retry_failed_pushes'));

  final AnalytikaId analytikaId;

  const SyncStatusAction(this.analytikaId);
}

@Log(tag: 'sync_status')
abstract final class SyncStatusLogs {
  @InfoLog('Sync asked from the settings.')
  void syncAsked({required int sent});

  @InfoLog('Sync skipped.')
  void syncSkipped({required SyncSkipReason reason});

  @InfoLog('Failed pushes retried from the settings.')
  void retried({required int failed});
}

final class PushLine with Parity {
  final DateTime queuedAt;
  final int attempts;
  final int maxAttempts;
  final DateTime nextRunAt;
  final String? error;

  const PushLine({
    required this.queuedAt,
    required this.attempts,
    required this.maxAttempts,
    required this.nextRunAt,
    required this.error,
  });

  factory PushLine.of(JobInfo push) => PushLine(
    queuedAt: push.createdAt,
    attempts: push.attempts,
    maxAttempts: push.maxAttempts,
    nextRunAt: push.nextRunAt,
    error: push.error?.message,
  );

  @override
  void props(ParityProps props) => props
    ..value(name: 'queuedAt', value: queuedAt)
    ..value(name: 'attempts', value: attempts)
    ..value(name: 'maxAttempts', value: maxAttempts)
    ..value(name: 'nextRunAt', value: nextRunAt)
    ..value(name: 'error', value: error);
}

final class SyncStatusState {
  DateTime? _lastSyncedAt;
  bool isSyncing;
  bool isMeteredSyncAllowed;
  int sentTasks;
  int pendingChanges;
  List<PushLine> pendingPushes;
  List<PushLine> failedPushes;
  JobInfo? _periodicSync;
  SyncResult? lastResult;

  SyncStatusState({
    required this._lastSyncedAt,
    required this.isSyncing,
    required this.isMeteredSyncAllowed,
    required this.sentTasks,
    required this.pendingChanges,
    required this.pendingPushes,
    required this.failedPushes,
    required this._periodicSync,
  });
}

final class SyncStatusProvider extends ProviderNotifier<SyncStatusState> {
  final _sync = Services.cloud.sync;

  SyncStatusProvider()
    : super(
        SyncStatusState(
          lastSyncedAt: Services.cloud.sync.lastSyncedAt.value,
          isSyncing: Services.cloud.sync.isSyncing.value,
          isMeteredSyncAllowed: Services.cloud.sync.isMeteredSyncAllowed.value,
          sentTasks: Services.cloud.sync.sentTasks.value,
          pendingChanges: Services.cloud.sync.pendingChanges.value,
          pendingPushes: Services.cloud.sync.pendingPushes.value.map(PushLine.of).toList(),
          failedPushes: Services.cloud.sync.failedPushes.value.map(PushLine.of).toList(),
          periodicSync: Services.cloud.sync.periodicSync.value,
        ),
      ) {
    _sync.lastSyncedAt.stream.listen(_onLastSyncedAt).store(this);
    _sync.isSyncing.stream.listen(_onSyncing).store(this);
    _sync.isMeteredSyncAllowed.stream.listen(_onMeteredSyncAllowed).store(this);
    _sync.sentTasks.stream.listen(_onSentTasks).store(this);
    _sync.pendingChanges.stream.listen(_onPendingChanges).store(this);
    _sync.pendingPushes.stream.listen(_onPendingPushes).store(this);
    _sync.failedPushes.stream.listen(_onFailedPushes).store(this);
    _sync.periodicSync.stream.listen(_onPeriodicSync).store(this);
  }

  Future<void> Function()? get onSyncNow => state.isSyncing ? null : _syncNow;

  Future<void> Function()? get onRetryFailed => state.failedPushes.isEmpty ? null : _retryFailed;

  Future<void> setMeteredSyncAllowed(bool isAllowed) => _sync.setMeteredSyncAllowed(isAllowed);

  Future<void> _syncNow() async {
    final result = await _sync.sync();
    if (isDisposed) return;
    switch (result) {
      case SyncQueued(:final tasks):
        log.syncStatus.syncAsked(sent: tasks);
      case SyncSkipped(:final reason):
        log.syncStatus.syncSkipped(reason: reason);
    }
    state.lastResult = result;
    notifyListeners();
  }

  Future<void> _retryFailed() async {
    log.syncStatus.retried(failed: state.failedPushes.length);
    await _sync.retryFailed();
  }

  void _onLastSyncedAt(DateTime? lastSyncedAt) {
    if (lastSyncedAt == state._lastSyncedAt) return;
    state._lastSyncedAt = lastSyncedAt;
    notifyListeners();
  }

  void _onSyncing(bool isSyncing) {
    if (isSyncing == state.isSyncing) return;
    state.isSyncing = isSyncing;
    notifyListeners();
  }

  void _onMeteredSyncAllowed(bool isAllowed) {
    if (isAllowed == state.isMeteredSyncAllowed) return;
    state.isMeteredSyncAllowed = isAllowed;
    notifyListeners();
  }

  void _onSentTasks(int sentTasks) {
    if (sentTasks == state.sentTasks) return;
    state.sentTasks = sentTasks;
    notifyListeners();
  }

  void _onPendingChanges(int pendingChanges) {
    if (pendingChanges == state.pendingChanges) return;
    state.pendingChanges = pendingChanges;
    notifyListeners();
  }

  void _onPendingPushes(List<JobInfo> pushes) {
    final lines = pushes.map(PushLine.of).toList();
    if (listEquals(lines, state.pendingPushes)) return;
    state.pendingPushes = lines;
    notifyListeners();
  }

  void _onFailedPushes(List<JobInfo> pushes) {
    final lines = pushes.map(PushLine.of).toList();
    if (listEquals(lines, state.failedPushes)) return;
    state.failedPushes = lines;
    notifyListeners();
  }

  void _onPeriodicSync(JobInfo? periodicSync) {
    if (periodicSync == state._periodicSync) return;
    state._periodicSync = periodicSync;
    notifyListeners();
  }
}

extension SyncStatusStateExtension on SyncStatusState {
  String get lastSyncedText {
    final at = _lastSyncedAt;
    return at == null ? S.syncStatus.neverSynced : '${S.syncStatus.lastSynced}: ${Format.date.dateTime(at.toLocal())}';
  }

  String get pendingChangesText => Format.number.integer(pendingChanges);

  String get sentTasksText => Format.number.integer(sentTasks);

  String get nextSyncText {
    final next = _periodicSync?.nextRunAt;
    return next == null ? S.syncStatus.notScheduled : Format.date.dateTime(next.toLocal());
  }
}
