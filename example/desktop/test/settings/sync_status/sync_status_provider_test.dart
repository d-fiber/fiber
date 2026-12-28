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
import 'package:desktop_app/src/features/settings/sync_status/sync_status_provider.dart';
import 'package:fiber_app/testing.dart';
import 'package:services/services.dart';

import '../../support/fake_services.dart';
import '../../support/sync_desk.dart';

void main() {
  setUp(resetProviderStats);

  notifierTest<SyncStatusProvider>(
    'a sync that sends the tasks shows how many were queued and sent',
    build: () => withFakes(sync: SyncDesk(const SyncQueued(3)), build: SyncStatusProvider.new),
    act: (provider) async {
      await provider.onSyncNow!();
      await pumpEventQueue();
    },
    expectNotifies: 3,
    verify: (provider) {
      expect((provider.state.lastResult! as SyncQueued).tasks, 3);
      expect(provider.state.lastSyncedText, isNot(S.syncStatus.neverSynced));
      expect(provider.state.sentTasksText, '3');
    },
  );

  notifierTest<SyncStatusProvider>(
    'a skipped sync shows its reason and keeps the last time',
    build: () => withFakes(sync: SyncDesk(const SyncSkipped(SyncSkipReason.offline)), build: SyncStatusProvider.new),
    act: (provider) async => provider.onSyncNow!(),
    expectNotifies: 1,
    verify: (provider) {
      expect((provider.state.lastResult! as SyncSkipped).reason, SyncSkipReason.offline);
      expect(provider.state.lastSyncedText, S.syncStatus.neverSynced);
    },
  );

  final metered = SyncDesk(const SyncSkipped(SyncSkipReason.offline));
  notifierTest<SyncStatusProvider>(
    'allowing the metered networks notifies once',
    build: () => withFakes(sync: metered, build: SyncStatusProvider.new),
    act: (provider) async {
      await provider.setMeteredSyncAllowed(true);
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) => expect(provider.state.isMeteredSyncAllowed, isTrue),
  );

  notifierTest<SyncStatusProvider>(
    'nothing to retry and no sync planned yet',
    build: () => withFakes(sync: SyncDesk(const SyncQueued(0)), build: SyncStatusProvider.new),
    expectNotifies: 0,
    verify: (provider) {
      expect(provider.onRetryFailed, isNull);
      expect(provider.state.pendingPushes, isEmpty);
      expect(provider.state.nextSyncText, S.syncStatus.notScheduled);
      expect(provider.state.pendingChangesText, '0');
    },
  );
}
