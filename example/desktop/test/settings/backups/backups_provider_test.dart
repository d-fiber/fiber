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

import 'package:desktop_app/gen/app/strings.g.dart';
import 'package:desktop_app/src/features/settings/backups/backups_provider.dart';
import 'package:fiber_app/testing.dart';
import 'package:services/services.dart';

import '../../support/backup_vault.dart';
import '../../support/fake_services.dart';

void main() {
  setUp(resetProviderStats);

  final vault = BackupVault(<Backup>[backupNumbered(id: 1)]);
  notifierTest<BackupsProvider>(
    'a kept backup is restored',
    build: () => withFakes(backups: vault, build: BackupsProvider.new),
    act: (provider) async => provider.restore(provider.state.backups.single),
    expectNotifies: 1,
    verify: (provider) {
      expect(vault.restored, <int>[1]);
      expect(provider.state.noticeText, S.backups.restored);
      expect(provider.state.isNoticeBad, isFalse);
    },
  );

  notifierTest<BackupsProvider>(
    'a backup gone in the meantime says it is no longer kept',
    build: () => withFakes(backups: BackupVault(), build: BackupsProvider.new),
    act: (provider) async => provider.restore(backupNumbered(id: 7)),
    expectNotifies: 1,
    verify: (provider) {
      expect(provider.state.notice, BackupsNotice.missing);
      expect(provider.state.noticeText, S.backups.missing);
      expect(provider.state.isNoticeBad, isTrue);
    },
  );

  notifierTest<BackupsProvider>(
    'a backup that does not read back is refused',
    build: () => withFakes(
      backups: BackupVault(<Backup>[backupNumbered(id: 2, payload: '')]),
      build: BackupsProvider.new,
    ),
    act: (provider) async => provider.restore(provider.state.backups.single),
    verify: (provider) => expect(provider.state.notice, BackupsNotice.corrupted),
  );

  final asking = BackupVault();
  notifierTest<BackupsProvider>(
    'backing up asks the service and says it is checked first',
    build: () => withFakes(backups: asking, build: BackupsProvider.new),
    act: (provider) async => provider.onBackUp!(),
    expectNotifies: 1,
    verify: (provider) {
      expect(asking.backUps, 1);
      expect(provider.state.notice, BackupsNotice.queued);
      expect(provider.state.lastBackupText, S.backups.noneYet);
    },
  );

  final deleting = BackupVault(<Backup>[backupNumbered(id: 1), backupNumbered(id: 2)]);
  notifierTest<BackupsProvider>(
    'a deleted backup leaves the list',
    build: () => withFakes(backups: deleting, build: BackupsProvider.new),
    act: (provider) async {
      await provider.delete(provider.state.backups.first);
      await pumpEventQueue();
    },
    expectNotifies: 2,
    verify: (provider) => expect(provider.state.backups.map((backup) => backup.id), <int>[2]),
  );

  final fewest = BackupVault()..backupsKept.value = 1;
  notifierTest<BackupsProvider>(
    'the count of kept backups stays between 1 and 20',
    build: () => withFakes(backups: fewest, build: BackupsProvider.new),
    act: (provider) async {
      expect(provider.onKeepFewer, isNull);
      await provider.onKeepMore!();
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) {
      expect(provider.state.backupsKeptText, '2');
      expect(provider.onKeepFewer, isNotNull);
    },
  );
}
