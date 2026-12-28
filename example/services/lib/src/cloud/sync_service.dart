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

import 'dart:async';

import 'package:fiber_services/fiber_services.dart';

import '../../gen/events/events.g.dart';
import '../../models/cloud/push_outcome.dart';
import '../../models/cloud/remote_answer.dart';
import '../../models/cloud/remote_rejection.dart';
import '../../models/cloud/sync_result.dart';
import '../../models/cloud/sync_skip_reason.dart';
import '../../models/tasks/task_id.dart';
import '../clock/clock_service.dart';
import '../device/device_service.dart';
import '../tasks/task_service.dart';
import 'remote_service.dart';

part '../../gen/analytika/cloud/sync_service.g.dart';
part '../../gen/events/cloud/sync_service.g.dart';
part '../../gen/jobs/cloud/sync_service.g.dart';
part '../../gen/log/cloud/sync_service.g.dart';

const Duration _syncPeriod = Duration(hours: 6);
const Duration _meteredWait = Duration(minutes: 15);
const Duration _pushTimeout = Duration(seconds: 30);
const Duration _syncDelay = Duration(seconds: 30);
const String _pushJob = 'push_task';

final PreferenceBoolean _isMeteredSyncAllowed = PreferenceBoolean(key: 'metered_sync_allowed');
final PreferenceDateTimeOrNull _lastSyncedAt = PreferenceDateTimeOrNull('last_synced_at');
final PreferenceStringOrNull _token = PreferenceStringOrNull.encrypted('sync_token');
final PreferenceInt _sentTasks = PreferenceInt(key: 'sent_tasks', min: 0);

@Log(tag: 'sync')
abstract final class SyncLogs {
  @InfoLog('Device registered.')
  void registered();

  @InfoLog('Sync skipped: {reason}.')
  void skipped({required SyncSkipReason reason});

  @InfoLog('{tasks} tasks queued for the server.')
  void queued({required int tasks});

  @DebugLog('Task {id} pushed, revision {revision}.')
  void pushed({required TaskId id, required int revision});

  @WarningLog('The server is busy: task {id} goes again in {seconds} s.')
  void delayed({required TaskId id, required int seconds});

  @ErrorLog('The server refused task {id}: {reason}.')
  void refused({required TaskId id, required RemoteRejection reason});

  @InfoLog('{failed} failed pushes queued again.')
  void retried({required int failed});

  @InfoLog('Sync done: {sentTasks} tasks sent.')
  void finished({required int sentTasks});
}

@Analytics(tag: 'sync')
abstract final class SyncAnalytics {
  @Track()
  void skipped({required SyncSkipReason reason});

  @Track()
  void delayed();

  @Track()
  void refused({required RemoteRejection reason});

  @Track()
  void finished({required int sentTasks});
}

@Job(name: 'sync_tasks')
final class SyncTasks extends JobTask {
  const SyncTasks();

  @override
  Duration? get every => _syncPeriod;

  @override
  List<JobRequirement> get requires => const <JobRequirement>[JobRequirement.network];

  @override
  Future<JobOutcome> run(JobContext context) async {
    await context.service<SyncService>().sync();
    return const JobOutcome.done();
  }
}

@Job(name: 'sync_soon')
final class SyncSoon extends JobTask {
  const SyncSoon();

  @override
  List<JobRequirement> get requires => const <JobRequirement>[JobRequirement.network];

  @override
  JobKey get unique => const JobKey('sync_soon');

  @override
  Future<JobOutcome> run(JobContext context) async {
    await context.service<SyncService>().sync();
    return const JobOutcome.done();
  }
}

@Job(name: _pushJob)
final class PushTask extends JobTask {
  final TaskId taskId;

  const PushTask(this.taskId);

  @override
  JobPriority get priority => JobPriority.high;

  @override
  List<JobRequirement> get requires => const <JobRequirement>[JobRequirement.network];

  @override
  JobKey get unique => JobKey('push:${taskId.value}');

  @override
  RetryPolicy get retry => const RetryPolicy.exponential(attempts: 6);

  @override
  Duration get timeout => _pushTimeout;

  @override
  Future<JobOutcome> run(JobContext context) async {
    final outcome = await context.service<SyncService>().push(taskId: taskId, idempotencyKey: context.idempotencyKey);
    return switch (outcome) {
      PushSent() || PushSkipped() => const JobOutcome.done(),
      PushDelayed(:final after) => JobOutcome.retry(after),
      PushRefused(:final reason) => JobOutcome.fail('The server refused the task: ${reason.name}.'),
    };
  }
}

@Job(name: 'finish_sync')
final class FinishSync extends JobTask {
  final int tasks;

  const FinishSync(this.tasks);

  @override
  Future<JobOutcome> run(JobContext context) async {
    await context.service<SyncService>().finish(tasks);
    return const JobOutcome.done();
  }
}

@Event('sync_finished')
final class SyncFinished {
  final int sentTasks;

  const SyncFinished(this.sentTasks);
}

/// Sends the changed tasks to the server through the jobs: half a minute after a change, every six hours, when the
/// device comes back online or wakes up, and when asked.
abstract interface class SyncService {
  /// When the last sync completed, in UTC, or null before the first one.
  Observable<DateTime?> get lastSyncedAt;

  /// Whether a sync waits for its pushes to end.
  Observable<bool> get isSyncing;

  /// Whether the tasks may be sent on a metered network, kept between two launches.
  Observable<bool> get isMeteredSyncAllowed;

  /// How many tasks the server accepted since the first launch.
  Observable<int> get sentTasks;

  /// How many changes of the tasks wait for the next sync.
  Observable<int> get pendingChanges;

  /// The pushes waiting for the network, for their time or for the jobs before them.
  Observable<List<JobInfo>> get pendingPushes;

  /// The pushes the server refused, or that used up their attempts.
  Observable<List<JobInfo>> get failedPushes;

  /// The sync that runs every six hours, with its next run and its last error.
  Observable<JobInfo?> get periodicSync;

  /// Sends what changed since the last sync, unless a sync runs or the network does not allow it.
  Future<SyncResult> sync();

  /// Sends the task [taskId] once for [idempotencyKey], as the push job of the task asks.
  Future<PushOutcome> push({required TaskId taskId, required String idempotencyKey});

  /// Queues again every failed push, then a new end of sync after them.
  Future<void> retryFailed();

  /// Marks the sync of [tasks] tasks done, as the last job of a sync asks.
  Future<void> finish(int tasks);

  /// Allows or forbids sending on a metered network, as [isMeteredSyncAllowed] reads.
  Future<void> setMeteredSyncAllowed(bool isAllowed);
}

@Service()
final class SyncServiceImpl extends ServiceImpl implements SyncService {
  final ClockService _clock;
  final RemoteService _remote;
  final TaskService _task;

  SyncServiceImpl({required this._clock, required this._remote, required this._task});

  final ObservableBoolean _isSyncing = ObservableBoolean();
  final ObservableInt _pendingChanges = ObservableInt(value: 0);

  @override
  Observable<DateTime?> get lastSyncedAt => _lastSyncedAt.observable();

  @override
  Observable<bool> get isSyncing => _isSyncing.observable();

  @override
  Observable<bool> get isMeteredSyncAllowed => _isMeteredSyncAllowed.observable();

  @override
  Observable<int> get sentTasks => _sentTasks.observable();

  @override
  Observable<int> get pendingChanges => _pendingChanges.observable();

  @override
  Observable<List<JobInfo>> get pendingPushes => readPendingPushes();

  @override
  Observable<List<JobInfo>> get failedPushes => readFailedPushes();

  @override
  Observable<JobInfo?> get periodicSync => readPeriodicSync();

  @override
  Future<SyncResult> sync() async {
    final reason = await skipReasonOf();
    if (reason != null) return skip(reason);
    return queueChanges();
  }

  @override
  Future<PushOutcome> push({required TaskId taskId, required String idempotencyKey}) =>
      sendTask(taskId: taskId, idempotencyKey: idempotencyKey);

  @override
  Future<void> retryFailed() async {
    final ids = await retryFailedPushes();
    await enqueueFinishSync(ids);
  }

  @override
  Future<void> finish(int tasks) async {
    await saveSync(tasks);
    _isSyncing.set(false);
    setPendingChanges(0);
    log.sync.finished(sentTasks: tasks);
    trackFinished(tasks);
    sendSyncFinished(tasks);
  }

  @override
  Future<void> setMeteredSyncAllowed(bool isAllowed) => saveIsMeteredSyncAllowed(isAllowed);

  @override
  Future<void> initialize() async {
    listenToTaskChanged();
    listenToDeviceWoke();
    listenToNetwork();
  }
}

extension on SyncServiceImpl {
  ObservableDerived<List<JobInfo>> readPendingPushes() => jobs.pending.map((infos) => infos.where(isPush).toList());

  bool isPush(JobInfo info) => info.name.value == _pushJob;

  ObservableDerived<List<JobInfo>> readFailedPushes() => jobs.failed.map((infos) => infos.where(isPush).toList());

  JobsObservable<JobInfo?> readPeriodicSync() => jobs.cloud.syncTasks.info;

  Future<SyncSkipReason?> skipReasonOf() async {
    if (_isSyncing.value) return SyncSkipReason.alreadyRunning;
    final network = await daemon.network.read();
    if (network == null || !network.isOnline) return SyncSkipReason.offline;
    if (network.isMetered == true && !_isMeteredSyncAllowed.value) return SyncSkipReason.meteredNetwork;
    return null;
  }

  SyncSkipped skip(SyncSkipReason reason) {
    log.sync.skipped(reason: reason);
    analytika.sync.skipped(reason: reason);
    return SyncSkipped(reason);
  }

  Future<SyncResult> queueChanges() async {
    _isSyncing.set(true);
    await readToken();
    final changed = _task.changedSince(_lastSyncedAt.value);
    final ids = <JobId>[for (final task in changed) await enqueuePushTask(task.id)];
    await enqueueFinishSync(ids);
    log.sync.queued(tasks: changed.length);
    return SyncQueued(changed.length);
  }

  Future<String> readToken() async {
    final token = _token.value;
    if (token != null) return token;
    final issued = await _remote.register();
    await _token.set(issued);
    log.sync.registered();
    return issued;
  }

  Future<JobId> enqueuePushTask(TaskId id) => jobs.cloud.pushTask.add(task: PushTask(id));

  Future<JobId> enqueueFinishSync(List<JobId> ids) =>
      jobs.cloud.finishSync.add(task: FinishSync(ids.length), after: ids);

  Future<PushOutcome> sendTask({required TaskId taskId, required String idempotencyKey}) async {
    final task = _task.snapshotOf(taskId);
    if (task == null) return const PushSkipped();
    final answer = await _remote.push(task: task, token: await readToken(), idempotencyKey: idempotencyKey);
    return outcomeOf(taskId: taskId, answer: answer);
  }

  Future<PushOutcome> outcomeOf({required TaskId taskId, required RemoteAnswer answer}) async {
    switch (answer) {
      case RemoteAccepted(:final revision):
        log.sync.pushed(id: taskId, revision: revision);
        return PushSent(revision);
      case RemoteRetryLater(:final retryAfterSeconds):
        log.sync.delayed(id: taskId, seconds: retryAfterSeconds);
        analytika.sync.delayed();
        return PushDelayed(Duration(seconds: retryAfterSeconds));
      case RemoteRejected(reason: RemoteRejection.unauthorized):
        await _token.reset();
        return const PushDelayed(Duration.zero);
      case RemoteRejected(:final reason):
        log.sync.refused(id: taskId, reason: reason);
        analytika.sync.refused(reason: reason);
        return PushRefused(reason);
      case RemoteUnknown():
        return const PushDelayed(_meteredWait);
    }
  }

  Future<List<JobId>> retryFailedPushes() async {
    final failed = readFailedPushes().value;
    for (final push in failed) {
      await jobs.retry(push.id);
    }
    analytika.retried(const AnalytikaId('sync_push'));
    log.sync.retried(failed: failed.length);
    return failed.map((push) => push.id).toList();
  }

  Future<void> saveSync(int tasks) async {
    await _lastSyncedAt.set(_clock.now());
    await _sentTasks.update((count) => count + tasks);
  }

  void setPendingChanges(int pendingChanges) => _pendingChanges.value = pendingChanges;

  void trackFinished(int tasks) => analytika.sync.finished(sentTasks: tasks);

  void sendSyncFinished(int tasks) => events.cloud.syncFinished.send(SyncFinished(tasks));

  Future<bool> saveIsMeteredSyncAllowed(bool isAllowed) => _isMeteredSyncAllowed.set(isAllowed);

  void listenToTaskChanged() => events.tasks.taskChanged.listen((_) => unawaited(onTaskChanged()));

  Future<void> onTaskChanged() async {
    _pendingChanges.increment();
    await jobs.cloud.syncSoon.add(task: const SyncSoon(), runAt: _clock.now().add(_syncDelay));
  }

  void listenToDeviceWoke() => events.device.deviceWoke.listen((_) => unawaited(sync()));

  void listenToNetwork() => daemon.network.stream
      .where((network) => network.isOnline && isInitialized.value)
      .listen((_) => unawaited(sync()));
}
