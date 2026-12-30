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
import 'package:services/gen/fakes.g.dart';
import 'package:services/services.dart';
import 'package:services/src/cloud/sync_service.dart';

import '../support/services_bed.dart';

const DeviceNetwork _cellular = DeviceNetwork(
  kind: NetworkKind.cellular,
  reachability: NetworkReachability.online,
  isMetered: true,
);

const String _longTitle =
    'A title far too long for the server, which keeps eighty characters at most in its own database';

void main() {
  test('a sync without network is skipped and recorded', () async {
    // Arrange
    await startServices();

    // Act
    final result = await Services.cloud.sync.sync();

    // Assert
    expect(result, const SyncSkipped(SyncSkipReason.offline));
    expect(Services.analytika.sync.skipped.sent, [const SyncSkippedSent(reason: SyncSkipReason.offline)]);
  });

  test('a sync on a metered network waits until it is allowed', () async {
    // Arrange
    await startServices();
    await goOnline(_cellular);

    // Act
    final result = await Services.cloud.sync.sync();

    // Assert
    expect(result, const SyncSkipped(SyncSkipReason.meteredNetwork));
  });

  test('allowing a metered network is kept in the preferences', () async {
    // Arrange
    final preferences = MemoryPreferencesStorage();
    await startServices(preferences: preferences);

    // Act
    await Services.cloud.sync.setMeteredSyncAllowed(true);

    // Assert
    expect(Services.cloud.sync.isMeteredSyncAllowed.value, isTrue);
    expect(preferences.values['metered_sync_allowed'], 'true');
  });

  test('a sync pushes each changed task, then finishes after them', () async {
    // Arrange
    await startServices();
    await goOnline(wifi);
    final finished = FakeEvents.cloud.syncFinished.record();
    Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));
    Services.tasks.task.add(const TaskDraft(title: 'Buy flowers', cost: flowers));

    // Act
    final result = await Services.cloud.sync.sync();
    await Jobs.idle;

    // Assert
    expect(result, const SyncQueued(2));
    expect(Services.cloud.sync.lastSyncedAt.value, isNotNull);
    expect(Services.cloud.sync.sentTasks.value, 2);
    expect(Services.cloud.sync.isSyncing.value, isFalse);
    expect(finished.single.sentTasks, 2);
    expect(Jobs.done.value.where((info) => info.name.value == 'push_task'), hasLength(2));
  });

  test('a busy server puts the push back for the time it asked', () async {
    // Arrange
    await startServices();
    await goOnline(wifi);
    Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));
    Services.tasks.task.add(const TaskDraft(title: 'Buy flowers', cost: flowers));
    Services.tasks.task.add(const TaskDraft(title: 'Buy milk', cost: bread));

    // Act
    await Services.cloud.sync.sync();
    await Jobs.idle;

    // Assert
    final push = Services.cloud.sync.pendingPushes.value.single;
    expect(push.attempts, 1);
    expect(Services.analytika.sync.delayed.sent, hasLength(1));
    expect(Logan.logs.messagesOfCurrentRun.any((message) => message.contains('goes again in 5 s')), isTrue);
  });

  test('a refused push fails for good, and the end of its sync is cancelled', () async {
    // Arrange
    await startServices();
    await goOnline(wifi);
    Services.tasks.task.add(const TaskDraft(title: _longTitle, cost: bread));

    // Act
    await Services.cloud.sync.sync();
    await Jobs.idle;

    // Assert
    expect(Services.cloud.sync.failedPushes.value, hasLength(1));
    expect(Jobs.cancelled.value.single.name.value, 'finish_sync');
    expect(Services.analytika.sync.refused.sent, [const SyncRefusedSent(reason: RemoteRejection.invalidTask)]);
  });

  test('the failed pushes go again, with a new end of sync after them', () async {
    // Arrange
    await startServices();
    await goOnline(wifi);
    final task = Services.tasks.task.add(const TaskDraft(title: _longTitle, cost: bread));
    await Services.cloud.sync.sync();
    await Jobs.idle;
    Services.tasks.task.edit(
      id: task.id,
      draft: const TaskDraft(title: 'Buy bread', cost: bread),
    );

    // Act
    await Services.cloud.sync.retryFailed();
    await Jobs.idle;

    // Assert
    expect(Services.cloud.sync.failedPushes.value, isEmpty);
    expect(Services.cloud.sync.sentTasks.value, 1);
  });

  test('the token of the device is asked once and kept encrypted', () async {
    // Arrange
    final preferences = MemoryPreferencesStorage();
    await startServices(preferences: preferences);
    await goOnline(wifi);
    Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));
    Services.tasks.task.add(const TaskDraft(title: 'Buy flowers', cost: flowers));

    // Act
    await Services.cloud.sync.sync();
    await Jobs.idle;

    // Assert
    expect(preferences.values['sync_token'], isNotNull);
    expect(preferences.values['sync_token'], isNot(contains('token-1')));
    expect(Logan.logs.messagesOfCurrentRun.where((message) => message == 'Device registered.'), hasLength(1));
  });

  test('a push of a task deleted since answers that there is nothing to send', () async {
    // Arrange
    await startServices();

    // Act
    final outcome = await Services.cloud.sync.push(taskId: const TaskId(404), idempotencyKey: 'key');

    // Assert
    expect(outcome, const PushSkipped());
  });

  test('a change of a task waits half a minute for the next sync', () async {
    // Arrange
    await startServices();

    // Act
    Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));
    await pumpEventQueue();

    // Assert
    expect(Services.cloud.sync.pendingChanges.value, 1);
    expect(Jobs.latest(const JobKey('sync_soon')).value?.state, JobState.queued);
  });

  test('the sync every six hours is scheduled at the start', () async {
    // Act
    await startServices();

    // Assert
    expect(Services.cloud.sync.periodicSync.value?.interval, const Duration(hours: 6));
    expect(FiberServices.jobRegistry.types.map((type) => type.name.value), contains('sync_tasks'));
    expect(const SyncTasks().requires, <JobRequirement>[JobRequirement.network]);
  });
}
