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

import 'package:app/gen/strings.g.dart';
import 'package:app/src/features/settings/settings_provider.dart';
import 'package:fiber_app/testing.dart';
import 'package:services/services.dart';

import '../support/fake_consent_service.dart';
import '../support/fake_services.dart';
import '../support/fake_sync_service.dart';

void main() {
  setUp(resetProviderStats);

  final completedAt = DateTime.utc(2026, 11, 28, 10);

  notifierTest<SettingsProvider>(
    'a sync that sends the tasks shows how many were sent',
    build: () => withFakes(
      sync: FakeSyncService(SyncDone(sentTasks: 3, completedAt: completedAt)),
      consent: FakeConsentService(),
      build: SettingsProvider.new,
    ),
    act: (provider) async {
      await provider.onSyncNow!();
      await pumpEventQueue();
    },
    expectNotifies: 2,
    verify: (provider) {
      expect((provider.state.lastResult! as SyncDone).sentTasks, 3);
      expect(provider.state.lastSyncedText, isNot(S.settings.neverSynced));
    },
  );

  notifierTest<SettingsProvider>(
    'a skipped sync shows its reason and keeps the last time',
    build: () => withFakes(
      sync: FakeSyncService(const SyncSkipped(SyncSkipReason.offline)),
      consent: FakeConsentService(),
      build: SettingsProvider.new,
    ),
    act: (provider) async => provider.onSyncNow!(),
    expectNotifies: 1,
    verify: (provider) {
      expect(
        (provider.state.lastResult! as SyncSkipped).reason,
        SyncSkipReason.offline,
      );
      expect(provider.state.lastSyncedText, S.settings.neverSynced);
    },
  );

  final metered = FakeSyncService(const SyncSkipped(SyncSkipReason.offline));
  notifierTest<SettingsProvider>(
    'allowing the metered networks notifies once',
    build: () => withFakes(
      sync: metered,
      consent: FakeConsentService(),
      build: SettingsProvider.new,
    ),
    act: (provider) async {
      await provider.setSyncOnMeteredNetwork(true);
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) => expect(provider.state.syncOnMeteredNetwork, isTrue),
  );

  notifierTest<SettingsProvider>(
    'sharing the analytics goes through the consent service',
    build: () => withFakes(
      sync: FakeSyncService(const SyncSkipped(SyncSkipReason.offline)),
      consent: FakeConsentService(),
      build: SettingsProvider.new,
    ),
    act: (provider) async {
      provider.setAnalyticsShared(true);
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) {
      expect(provider.state.isAnalyticsShared, isTrue);
      expect(Services.privacy.consent.isAnalyticsShared.value, isTrue);
    },
  );
}
