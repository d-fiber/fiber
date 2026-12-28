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

part '../../../../gen/log/settings/backups/backups_provider.g.dart';

const int _fewestKept = 1;
const int _mostKept = 20;

enum BackupsAction {
  backUp(AnalytikaId('back_up_now')),
  restore(AnalytikaId('restore_backup')),
  delete(AnalytikaId('delete_backup'));

  final AnalytikaId analytikaId;

  const BackupsAction(this.analytikaId);
}

enum BackupsNotice { queued, restored, missing, corrupted, deleted }

@Log(tag: 'backups')
abstract final class BackupsLogs {
  @InfoLog('Backup asked from the settings.')
  void asked();

  @WarningLog('Backup {id} refused: {notice}.')
  void refused({required int id, required BackupsNotice notice});
}

final class BackupsState {
  List<Backup> backups;
  JobInfo? _lastBackup;
  int backupsKept;
  BackupsNotice? notice;

  BackupsState({required this.backups, required this._lastBackup, required this.backupsKept});
}

final class BackupsProvider extends ProviderNotifier<BackupsState> {
  final _backup = Services.backup.backup;

  BackupsProvider()
    : super(
        BackupsState(
          backups: Services.backup.backup.backups.value,
          lastBackup: Services.backup.backup.lastBackup.value,
          backupsKept: Services.backup.backup.backupsKept.value,
        ),
      ) {
    _backup.backups.stream.listen(_onBackups).store(this);
    _backup.lastBackup.stream.listen(_onLastBackup).store(this);
    _backup.backupsKept.stream.listen(_onBackupsKept).store(this);
  }

  Future<void> Function()? get onBackUp => state.isBackingUp ? null : _backUp;

  Future<void> Function()? get onKeepFewer => state.backupsKept > _fewestKept ? _keepFewer : null;

  Future<void> Function()? get onKeepMore => state.backupsKept < _mostKept ? _keepMore : null;

  void restore(Backup backup) {
    try {
      _backup.restore(backup.id);
    } on Object catch (error) {
      final notice = switch (error) {
        BackupMissingError() => BackupsNotice.missing,
        BackupCorruptedError() => BackupsNotice.corrupted,
        _ => null,
      };
      if (notice == null) rethrow;
      log.backups.refused(id: backup.id, notice: notice);
      _notify(notice);
      return;
    }
    _notify(BackupsNotice.restored);
  }

  Future<void> delete(Backup backup) async {
    await _backup.delete(backup.id);
    _notify(BackupsNotice.deleted);
  }

  Future<void> _backUp() async {
    log.backups.asked();
    await _backup.backUp();
    _notify(BackupsNotice.queued);
  }

  Future<void> _keepFewer() => _backup.setBackupsKept(state.backupsKept - 1);

  Future<void> _keepMore() => _backup.setBackupsKept(state.backupsKept + 1);

  void _notify(BackupsNotice notice) {
    if (isDisposed || notice == state.notice) return;
    state.notice = notice;
    notifyListeners();
  }

  void _onBackups(List<Backup> backups) {
    if (listEquals(backups, state.backups)) return;
    state.backups = backups;
    notifyListeners();
  }

  void _onLastBackup(JobInfo? lastBackup) {
    if (lastBackup == state._lastBackup) return;
    state._lastBackup = lastBackup;
    notifyListeners();
  }

  void _onBackupsKept(int count) {
    if (count == state.backupsKept) return;
    state.backupsKept = count;
    notifyListeners();
  }
}

extension BackupsStateExtension on BackupsState {
  String get backupsKeptText => Format.number.integer(backupsKept);

  bool get isBackingUp => _lastBackup?.state.isFinished == false;

  String get lastBackupText {
    final job = _lastBackup;
    if (job == null) return S.backups.noneYet;
    if (!job.state.isFinished) return S.backups.checking;
    final error = job.error?.message;
    if (error != null) return '${S.backups.refused}: $error';
    return '${S.backups.lastKept}: ${Format.date.dateTime((job.finishedAt ?? job.updatedAt).toLocal())}';
  }

  String? get noticeText => switch (notice) {
    null => null,
    BackupsNotice.queued => S.backups.queued,
    BackupsNotice.restored => S.backups.restored,
    BackupsNotice.missing => S.backups.missing,
    BackupsNotice.corrupted => S.backups.corrupted,
    BackupsNotice.deleted => S.backups.deleted,
  };

  bool get isNoticeBad => notice == BackupsNotice.missing || notice == BackupsNotice.corrupted;
}
