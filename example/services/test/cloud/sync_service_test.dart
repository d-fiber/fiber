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

import 'package:fiber_services/testing.dart';
import 'package:services/gen/fakes.g.dart';
import 'package:services/models/cloud/tasks_sync_skipped.dart';
import 'package:services/models/cloud/tasks_synced.dart';
import 'package:services/services.dart';
import 'package:services/src/tasks/task_service.dart';

import '../support/services_bed.dart';

void main() {
  test('a sync with no network reported is skipped as offline', () async {
    await FiberServices.startForTest();
    reportNoNetwork();

    final result = await Services.cloud.sync.sync();

    expect(result, isA<SyncSkipped>());
    expect((result as SyncSkipped).reason, SyncSkipReason.offline);
    expect(Services.cloud.sync.lastSyncedAt.value, isNull);
  });

  test('a sync behind a login page is skipped as offline', () async {
    await FiberServices.startForTest();
    Daemon.instance.debugNetwork(DeviceNetwork.testCaptive);

    final result = await Services.cloud.sync.sync();

    expect((result as SyncSkipped).reason, SyncSkipReason.offline);
    expect(Logan.logs.messagesOfCurrentRun, contains('Sync skipped: offline.'));
  });

  test('a sync on a metered network waits for the permission', () async {
    await FiberServices.startForTest();
    Daemon.instance.debugNetwork(DeviceNetwork.testCellular);

    final result = await Services.cloud.sync.sync();

    expect((result as SyncSkipped).reason, SyncSkipReason.meteredNetwork);
  });

  test('a skipped sync is recorded with its reason', () async {
    await FiberServices.startForTest();
    reportNoNetwork();

    await Services.cloud.sync.sync();

    final event = Analytika.events.ofSession(Analytika.sessions.currentId!).value.last;
    expect(event.name, TasksSyncSkipped.eventName);
    expect(event.fields, {'reason': 'offline'});
  });

  test('a sync on a metered network runs once it is allowed', () async {
    await FiberServices.startForTest();
    Daemon.instance.debugNetwork(DeviceNetwork.testCellular);
    await Services.cloud.sync.setMeteredSyncAllowed(true);

    final result = await Services.cloud.sync.sync();

    expect(result, isA<SyncDone>());
    expect(Services.cloud.sync.isMeteredSyncAllowed.value, isTrue);
  });

  test('an online sync sends the changed tasks and keeps its time', () async {
    await FiberServices.startForTest();
    Daemon.instance.debugNetwork(DeviceNetwork.testWifi);
    Services.tasks.task.add(title: 'Buy bread', cost: bread);
    Services.tasks.task.add(title: 'Buy flowers', cost: flowers);

    final result = await Services.cloud.sync.sync();

    final done = result as SyncDone;
    expect(done.sentTasks, 2);
    expect(Services.cloud.sync.lastSyncedAt.value, done.completedAt);
    expect(Services.cloud.sync.isSyncing.value, isFalse);
    expect(Analytika.events.namesOfCurrentSession.last, TasksSynced.eventName);
    expect(Logan.logs.messagesOfCurrentRun, contains('Tasks synced.'));
  });

  test('a second sync sends only what changed after the first', () async {
    await FiberServices.startForTest();
    Daemon.instance.debugNetwork(DeviceNetwork.testWifi);
    Services.tasks.task.add(title: 'Buy bread', cost: bread);
    await Services.cloud.sync.sync();

    final result = await Services.cloud.sync.sync();

    expect((result as SyncDone).sentTasks, 0);
  });

  test('a sync asked while one runs is skipped', () async {
    await FiberServices.startForTest();
    Daemon.instance.debugNetwork(DeviceNetwork.testWifi);
    final first = Services.cloud.sync.sync();

    final second = await Services.cloud.sync.sync();

    expect((second as SyncSkipped).reason, SyncSkipReason.alreadyRunning);
    expect(await first, isA<SyncDone>());
  });

  test('each change of the tasks waits for the next sync', () async {
    await FiberServices.startForTest();
    Daemon.instance.debugNetwork(DeviceNetwork.testWifi);
    final task = Services.tasks.task.add(title: 'Buy bread', cost: bread);
    Services.tasks.task.toggle(task.id);

    final pending = Services.cloud.sync.pendingChanges.value;
    await Services.cloud.sync.sync();

    expect(pending, 2);
    expect(Services.cloud.sync.pendingChanges.value, 0);
  });

  test('a change sent without the tasks counts as well', () async {
    await FiberServices.startForTest();

    FakeEvents.tasks.taskChanged.send(const TaskChanged(TaskId(1)));

    expect(Services.cloud.sync.pendingChanges.value, 1);
  });
}
