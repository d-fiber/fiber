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

import 'package:fiber_app_services/fiber_app_services.dart';
import 'package:fiber_app_services/testing.dart';
import 'package:services/services.dart';
import 'package:services/src/backup/backup_service.dart';

import '../support/services_bed.dart';

Future<Backup> _backUp() async {
  await Services.backup.backup.backUp();
  await Jobs.idle;
  return Services.backup.backup.backups.value.first;
}

void main() {
  test('a backup is checked in the background, then kept with its checksum', () async {
    // Arrange
    await startServices();
    await Jobs.idle;
    Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));

    // Act
    final backup = await _backUp();

    // Assert
    expect(backup.taskCount, 1);
    expect(backup.checksum, VerifyBackup.checksumOf(backup.payload));
    expect(Services.backup.backup.lastBackup.value?.state, JobState.done);
    expect(Services.analytika.backup.created.sent.last, const BackupCreatedSent(tasks: 1));
  });

  test('a backup whose payload was changed fails its check and is not kept', () async {
    // Arrange
    await startServices();
    await Jobs.idle;
    final kept = Services.backup.backup.backups.value.length;

    // Act
    final id = await Jobs.enqueue(task: const VerifyBackup(payload: '[]', checksum: 1, tasks: 0));
    await Jobs.enqueue(
      task: const StoreBackup(payload: '[]', checksum: 1, tasks: 0),
      after: <JobId>[id],
    );
    await Jobs.idle;

    // Assert
    expect(Jobs.key(id).value?.state, JobState.failed);
    expect(Services.backup.backup.backups.value, hasLength(kept));
  });

  test('restoring a backup puts its tasks back and records it', () async {
    // Arrange
    await startServices();
    await Jobs.idle;
    Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));
    final backup = await _backUp();
    Services.tasks.task.add(const TaskDraft(title: 'Buy flowers', cost: flowers));

    // Act
    Services.backup.backup.restore(backup.id);

    // Assert
    expect(Services.tasks.task.tasks.value.single.title, 'Buy bread');
    expect(Services.analytika.backup.restored.sent, [const BackupRestoredSent(tasks: 1)]);
  });

  test('a backup that is not kept throws a BackupMissingError', () async {
    // Arrange
    await startServices();

    // Act
    void restore() => Services.backup.backup.restore(404);

    // Assert
    expect(restore, throwsA(isA<BackupMissingError>()));
  });

  test('a backup kept without its check is refused at restore, logged and kept by Blackbox', () async {
    // Arrange
    await startServices();
    await Jobs.idle;
    await Jobs.enqueue(task: const StoreBackup(payload: '[{', checksum: 1, tasks: 1));
    await Jobs.idle;
    final corrupted = Services.backup.backup.backups.value.first;

    // Act
    void restore() => Services.backup.backup.restore(corrupted.id);

    // Assert
    expect(restore, throwsA(isA<BackupCorruptedError>()));
    expect(Services.analytika.backup.corrupted.sent, hasLength(1));
    expect(Logan.logs.messagesOfCurrentRun, contains('Backup ${corrupted.id} does not read back.'));
    expect(Blackbox.latest(1).value.single.type, 'FormatException');
  });

  test('only the newest backups are kept', () async {
    // Arrange
    await startServices();
    await Jobs.idle;
    await Services.backup.backup.setBackupsKept(1);

    // Act
    await _backUp();

    // Assert
    expect(Services.backup.backup.backups.value, hasLength(1));
    expect(Services.backup.backup.backupsKept.value, 1);
  });

  test('a dropped backup is no longer kept', () async {
    // Arrange
    await startServices();
    final backup = await _backUp();

    // Act
    await Services.backup.backup.delete(backup.id);

    // Assert
    expect(Services.backup.backup.backups.value.where((kept) => kept.id == backup.id), isEmpty);
  });

  test('the daily backup queues none at a first launch without tasks', () async {
    // Arrange
    await startServices();

    // Act
    await Jobs.idle;

    // Assert
    expect(Services.backup.backup.backups.value, isEmpty);
    expect(Logan.logs.messagesOfCurrentRun, contains('No change since the newest backup: none queued.'));
  });

  test('the daily backup queues none when the tasks did not change', () async {
    // Arrange
    await startServices();
    Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));
    await _backUp();

    // Act
    await Services.backup.backup.backUpChanges();
    await Jobs.idle;

    // Assert
    expect(Services.backup.backup.backups.value, hasLength(1));
  });

  test('the daily backup queues one once a task changed', () async {
    // Arrange
    await startServices();
    Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));
    await _backUp();
    Services.tasks.task.add(const TaskDraft(title: 'Buy flowers', cost: flowers));

    // Act
    await Services.backup.backup.backUpChanges();
    await Jobs.idle;

    // Assert
    expect(Services.backup.backup.backups.value.first.taskCount, 2);
  });
}
