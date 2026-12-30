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

import 'dart:convert';

import 'package:fiber_app_services/fiber_app_services.dart';

import '../../models/backup/backup.dart';
import '../../models/backup/backup_corrupted_error.dart';
import '../../models/backup/backup_missing_error.dart';
import '../../models/backup/backup_shelf.dart';
import '../../models/tasks/task_snapshot.dart';
import '../clock/clock_service.dart';
import '../tasks/task_service.dart';

part '../../gen/analytika/backup/backup_service.g.dart';
part '../../gen/jobs/backup/backup_service.g.dart';
part '../../gen/log/backup/backup_service.g.dart';

const Duration _backupPeriod = Duration(days: 1);
const JobKey _storeKey = JobKey('store_backup');
const int _fnvOffset = 0x811c9dc5;
const int _fnvPrime = 0x01000193;

final PreferenceObject<BackupShelf> _shelf = PreferenceObject.encrypted(
  key: 'backup_shelf',
  defaultValue: const BackupShelf(),
);
final PreferenceInt _backupsKept = PreferenceInt(key: 'backups_kept', defaultValue: 5, min: 1, max: 20);

@Log(tag: 'backup')
abstract final class BackupLogs {
  @InfoLog('Backup of {tasks} tasks queued.')
  void queued({required int tasks});

  @InfoLog('Backup {id} of {tasks} tasks kept.')
  void kept({required int id, required int tasks});

  @DebugLog('No change since the newest backup: none queued.')
  void unchanged();

  @DebugLog('{count} old backups dropped.')
  void dropped({required int count});

  @InfoLog('Backup {id} restored: {tasks} tasks.')
  void restored({required int id, required int tasks});

  @ErrorLog('Backup {id} does not read back.')
  void corrupted({required int id});
}

@Analytics(tag: 'backup')
abstract final class BackupAnalytics {
  @Track()
  void created({required int tasks});

  @Track()
  void restored({required int tasks});

  @Track()
  void corrupted();
}

@Job(name: 'verify_backup', isBackground: true)
final class VerifyBackup extends JobTask {
  final String payload;
  final int checksum;
  final int tasks;

  const VerifyBackup({required this.payload, required this.checksum, required this.tasks});

  static int checksumOf(String payload) {
    var hash = _fnvOffset;
    for (final byte in utf8.encode(payload)) {
      hash = ((hash ^ byte) * _fnvPrime) & 0xffffffff;
    }
    return hash;
  }

  @override
  Future<JobOutcome> run(JobContext context) async {
    if (checksumOf(payload) != checksum) return const JobOutcome.fail('The checksum of the backup does not match.');
    context.progress(0.5);
    final decoded = jsonDecode(payload);
    if (decoded is! List<Object?> || decoded.length != tasks) {
      return JobOutcome.fail('The backup holds ${decoded is List<Object?> ? decoded.length : 0} tasks, not $tasks.');
    }
    context.progress(1);
    return const JobOutcome.done();
  }
}

@Job(name: 'store_backup')
final class StoreBackup extends JobTask {
  final String payload;
  final int checksum;
  final int tasks;

  const StoreBackup({required this.payload, required this.checksum, required this.tasks});

  @override
  JobKey get unique => _storeKey;

  @override
  Future<JobOutcome> run(JobContext context) async {
    await context.service<BackupService>().keep(payload: payload, checksum: checksum, tasks: tasks);
    return const JobOutcome.done();
  }
}

@Job(name: 'auto_backup')
final class AutoBackup extends JobTask {
  const AutoBackup();

  @override
  Duration? get every => _backupPeriod;

  @override
  JobPriority get priority => JobPriority.low;

  @override
  Future<JobOutcome> run(JobContext context) async {
    await context.service<BackupService>().backUpChanges();
    return const JobOutcome.done();
  }
}

/// Backs the tasks up in an encrypted preference, every day and when asked: a background job checks each backup
/// before it is kept, and a backup that no longer reads back is refused rather than restored.
abstract interface class BackupService {
  /// The backups kept, the newest first.
  Observable<List<Backup>> get backups;

  /// The last backup asked for, while it is checked and once it is kept or refused.
  Observable<JobInfo?> get lastBackup;

  /// How many backups are kept, from 1 to 20, the oldest dropped first.
  Observable<int> get backupsKept;

  /// Queues a backup of every task: it is checked in the background, then kept.
  Future<void> backUp();

  /// Queues a backup like [backUp] only when the tasks changed since the newest backup, as the daily job asks: a first
  /// launch without tasks, or a day without changes, costs no backup.
  Future<void> backUpChanges();

  /// Keeps the backup of [tasks] tasks held in [payload], as the job that stores a checked backup asks.
  Future<void> keep({required String payload, required int checksum, required int tasks});

  /// Puts the tasks of the backup [id] in place of the tasks, and throws a [BackupMissingError] when it is not kept,
  /// or a [BackupCorruptedError] when it does not read back.
  void restore(int id);

  /// Drops the backup [id].
  Future<void> delete(int id);

  /// Changes how many backups are kept, as [backupsKept] reads.
  Future<void> setBackupsKept(int count);
}

@Service()
final class BackupServiceImpl extends ServiceImpl implements BackupService {
  final ClockService _clock;
  final TaskService _task;

  BackupServiceImpl({required this._clock, required this._task});

  @override
  Observable<List<Backup>> get backups => readBackups();

  @override
  Observable<JobInfo?> get lastBackup => readLastBackup();

  @override
  Observable<int> get backupsKept => _backupsKept.observable();

  @override
  Future<void> backUp() async {
    final snapshots = snapshotSnapshots();
    final payload = jsonEncode(snapshots);
    await enqueueBackup(payload: payload, tasks: snapshots.length);
    log.backup.queued(tasks: snapshots.length);
  }

  @override
  Future<void> backUpChanges() async {
    final snapshots = snapshotSnapshots();
    final payload = jsonEncode(snapshots);
    if (isUnchanged(payload: payload, tasks: snapshots.length)) {
      log.backup.unchanged();
      return;
    }
    await enqueueBackup(payload: payload, tasks: snapshots.length);
    log.backup.queued(tasks: snapshots.length);
  }

  @override
  Future<void> keep({required String payload, required int checksum, required int tasks}) async {
    await saveBackup(payload: payload, checksum: checksum, tasks: tasks);
    trackCreated(tasks);
  }

  @override
  void restore(int id) {
    final backup = findBackup(id);
    if (backup == null) throw BackupMissingError(id);
    final snapshots = readSnapshots(backup);
    _task.replace(snapshots);
    log.backup.restored(id: id, tasks: snapshots.length);
    trackRestored(snapshots.length);
  }

  @override
  Future<void> delete(int id) => saveShelf(id);

  @override
  Future<void> setBackupsKept(int count) => saveBackupsKept(count);
}

extension on BackupServiceImpl {
  ObservableDerived<List<Backup>> readBackups() => _shelf.observable().map((shelf) => shelf.backups);

  JobsObservable<JobInfo?> readLastBackup() => jobs.latest(_storeKey);

  List<TaskSnapshot> snapshotSnapshots() => _task.snapshot();

  Future<void> enqueueBackup({required String payload, required int tasks}) async {
    final checksum = VerifyBackup.checksumOf(payload);
    final verified = await jobs.backup.verifyBackup.add(
      task: VerifyBackup(payload: payload, checksum: checksum, tasks: tasks),
    );
    await jobs.backup.storeBackup.add(
      task: StoreBackup(payload: payload, checksum: checksum, tasks: tasks),
      after: <JobId>[verified],
    );
  }

  bool isUnchanged({required String payload, required int tasks}) {
    final newest = _shelf.value.backups.firstOrNull;
    if (newest == null) return tasks == 0;
    return newest.checksum == VerifyBackup.checksumOf(payload);
  }

  Future<void> saveBackup({required String payload, required int checksum, required int tasks}) async {
    final now = _clock.now();
    final backup = Backup(
      id: now.millisecondsSinceEpoch,
      createdAt: now,
      taskCount: tasks,
      checksum: checksum,
      payload: payload,
    );
    final kept = <Backup>[backup, ..._shelf.value.backups];
    final dropped = kept.length - _backupsKept.value;
    await _shelf.set(BackupShelf(backups: kept.take(_backupsKept.value).toList()));
    log.backup.kept(id: backup.id, tasks: tasks);
    if (dropped > 0) log.backup.dropped(count: dropped);
  }

  void trackCreated(int tasks) => analytika.backup.created(tasks: tasks);

  Backup? findBackup(int id) => _shelf.value.backups.where((backup) => backup.id == id).firstOrNull;

  List<TaskSnapshot> readSnapshots(Backup backup) {
    try {
      final snapshots = (jsonDecode(backup.payload) as List<Object?>).map(TaskSnapshot.fromJson).toList();
      if (VerifyBackup.checksumOf(backup.payload) != backup.checksum || snapshots.length != backup.taskCount) {
        throw BackupCorruptedError(backup.id);
      }
      return snapshots;
    } on Object catch (error, stackTrace) {
      log.backup.corrupted(id: backup.id);
      analytika.backup.corrupted();
      Blackbox.record(error: error, stackTrace: stackTrace);
      throw BackupCorruptedError(backup.id);
    }
  }

  void trackRestored(int tasks) => analytika.backup.restored(tasks: tasks);

  Future<bool> saveShelf(int id) =>
      _shelf.update((shelf) => BackupShelf(backups: shelf.backups.where((backup) => backup.id != id).toList()));

  Future<bool> saveBackupsKept(int count) => _backupsKept.set(count);
}
