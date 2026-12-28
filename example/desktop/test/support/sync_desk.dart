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

final class SyncDesk {
  final SyncResult nextResult;
  final DateTime syncedAt = DateTime.utc(2026, 11, 28, 10);
  final ObservableObjectOrNull<DateTime> lastSyncedAt = ObservableObjectOrNull<DateTime>();
  final ObservableBoolean isMeteredSyncAllowed = ObservableBoolean();
  final ObservableInt sentTasks = ObservableInt(value: 0);
  int syncs = 0;

  SyncDesk(this.nextResult);

  SyncService get service => FakeSyncService(
    lastSyncedAt: lastSyncedAt.observable(),
    isSyncing: const Observable<bool>.constant(false),
    isMeteredSyncAllowed: isMeteredSyncAllowed.observable(),
    sentTasks: sentTasks.observable(),
    pendingChanges: const Observable<int>.constant(0),
    pendingPushes: const Observable<List<JobInfo>>.constant(<JobInfo>[]),
    failedPushes: const Observable<List<JobInfo>>.constant(<JobInfo>[]),
    periodicSync: const Observable<JobInfo?>.constant(null),
    sync: _sync,
    setMeteredSyncAllowed: (isAllowed) async => isMeteredSyncAllowed.value = isAllowed,
  );

  Future<SyncResult> _sync() async {
    syncs++;
    if (nextResult case SyncQueued(:final tasks)) {
      lastSyncedAt.value = syncedAt;
      sentTasks.value += tasks;
    }
    return nextResult;
  }
}
