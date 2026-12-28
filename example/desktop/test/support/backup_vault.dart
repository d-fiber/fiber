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
import 'package:services/gen/fakes.g.dart';
import 'package:services/services.dart';

final class BackupVault {
  final ObservableObject<List<Backup>> backups;
  final ObservableInt backupsKept = ObservableInt(value: 5);
  final List<int> restored = <int>[];
  int backUps = 0;

  BackupVault([List<Backup> backups = const <Backup>[]]) : backups = ObservableObject<List<Backup>>(value: backups);

  BackupService get service => FakeBackupService(
    backups: backups.observable(),
    lastBackup: const Observable<JobInfo?>.constant(null),
    backupsKept: backupsKept.observable(),
    backUp: () async => backUps++,
    restore: _restore,
    delete: (id) async => backups.value = backups.value.where((backup) => backup.id != id).toList(),
    setBackupsKept: (count) async => backupsKept.value = count,
  );

  void _restore(int id) {
    final backup = backups.value.where((backup) => backup.id == id).firstOrNull;
    if (backup == null) throw BackupMissingError(id);
    if (backup.payload.isEmpty) throw BackupCorruptedError(id);
    restored.add(id);
  }
}

Backup backupNumbered({required int id, String payload = '[]'}) =>
    Backup(id: id, createdAt: DateTime.utc(2026, 11, 28, 9, id), taskCount: 0, checksum: 0, payload: payload);
