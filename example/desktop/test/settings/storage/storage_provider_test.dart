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

import 'package:desktop_app/src/features/settings/storage/storage_provider.dart';
import 'package:fiber_app/desktop.dart';
import 'package:fiber_app/testing.dart';
import 'package:services/gen/fakes.g.dart';
import 'package:services/services.dart';

import '../../support/fake_services.dart';

final class _Store {
  final ObservableObject<List<MediaUsage>> usage = ObservableObject<List<MediaUsage>>(
    value: const <MediaUsage>[
      MediaUsage(kind: MediaKind.image, count: 3, bytes: 3000),
      MediaUsage(kind: MediaKind.video, count: 1, bytes: 7000),
    ],
  );
  final ObservableInt budgetBytes = ObservableInt(value: 100 * 1024 * 1024);
  final ObservableObject<Duration> maxAge = ObservableObject<Duration>(value: const Duration(days: 30));
  final List<MediaKind> cleared = <MediaKind>[];
  int trims = 0;

  StorageService get service => FakeStorageService(
    usage: usage.observable(),
    mediaBudgetBytes: budgetBytes.observable(),
    mediaMaxAge: maxAge.observable(),
    clear: (kind) async {
      cleared.add(kind);
      usage.value = usage.value.where((entry) => entry.kind != kind).toList();
    },
    trim: () async => trims++,
    setMediaBudgetBytes: (bytes) async => budgetBytes.value = bytes,
    setMediaMaxAge: (age) async => maxAge.value = age,
  );
}

void main() {
  setUp(resetProviderStats);

  notifierTest<StorageProvider>(
    'the storage adds up the room of every kind and finds the chosen budget',
    build: () => withFakes(storage: _Store().service, build: StorageProvider.new),
    expectNotifies: 0,
    verify: (provider) {
      expect(provider.state.totalBytes, 10000);
      expect(provider.state.budget, StorageBudget.medium);
      expect(provider.state.maxAgeChoice, StorageMaxAge.month);
    },
  );

  final clearing = _Store();
  notifierTest<StorageProvider>(
    'clearing a kind asks the service and drops its row',
    build: () => withFakes(storage: clearing.service, build: StorageProvider.new),
    act: (provider) async {
      await provider.clear(MediaKind.video);
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) {
      expect(clearing.cleared, <MediaKind>[MediaKind.video]);
      expect(provider.state.totalBytes, 3000);
    },
  );

  final choosing = _Store();
  notifierTest<StorageProvider>(
    'a new budget and a new age go to the service',
    build: () => withFakes(storage: choosing.service, build: StorageProvider.new),
    act: (provider) async {
      await provider.setBudget(StorageBudget.huge);
      await provider.setMaxAge(StorageMaxAge.week);
      await provider.trim();
      await pumpEventQueue();
    },
    expectNotifies: 2,
    verify: (provider) {
      expect(provider.state.budget, StorageBudget.huge);
      expect(provider.state.maxAgeChoice, StorageMaxAge.week);
      expect(choosing.trims, 1);
    },
  );
}
