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
import 'package:services/models/tasks/task_added.dart';
import 'package:services/models/tasks/task_completed.dart';
import 'package:services/services.dart';

import '../support/services_bed.dart';

void main() {
  test('the tasks start empty with the default budget', () async {
    await FiberServices.startForTest();

    final service = Services.tasks.task;

    expect(service.tasks.value, isEmpty);
    expect(service.budget.value, const Cost(minorUnits: 5000, currencyCode: 'EUR'));
    expect(service.openTotal.value, const Cost(minorUnits: 0, currencyCode: 'EUR'));
    expect(Logan.logs.messagesOfCurrentRun, contains('0 tasks loaded.'));
  });

  test('an added task is kept in the database and logged', () async {
    final bed = await FiberServices.startForTest();

    final task = Services.tasks.task.add(title: '  Buy bread ', cost: bread);

    expect(task.title, 'Buy bread');
    expect(task.isDone, isFalse);
    expect(Services.tasks.task.tasks.value, <Task>[task]);
    final rows = bed.database.select('SELECT title, cost_minor_units, cost_currency FROM services_items');
    expect(rows.single['title'], 'Buy bread');
    expect(rows.single['cost_minor_units'], 250);
    expect(rows.single['cost_currency'], 'EUR');
    expect(Logan.logs.messagesOfCurrentRun, contains('Task added.'));
  });

  test('an added task is recorded', () async {
    await FiberServices.startForTest();

    Services.tasks.task.add(title: 'Buy bread', cost: bread);

    expect(Analytika.events.namesOfCurrentSession, <AnalytikaEventName>[TaskAdded.eventName]);
  });

  test('a blank title throws a TaskTitleEmptyError', () async {
    await FiberServices.startForTest();

    Task add() => Services.tasks.task.add(title: '   ', cost: bread);

    expect(add, throwsA(isA<TaskTitleEmptyError>()));
    expect(Services.tasks.task.tasks.value, isEmpty);
  });

  test('toggling a task marks it done and records it', () async {
    await FiberServices.startForTest();
    final task = Services.tasks.task.add(title: 'Buy bread', cost: bread);

    Services.tasks.task.toggle(task.id);

    expect(Services.tasks.task.tasks.value.single.isDone, isTrue);
    expect(Analytika.events.namesOfCurrentSession.last, TaskCompleted.eventName);
    expect(Logan.logs.messagesOfCurrentRun, contains('Task done.'));
  });

  test('toggling a done task opens it again', () async {
    await FiberServices.startForTest();
    final task = Services.tasks.task.add(title: 'Buy bread', cost: bread);
    Services.tasks.task.toggle(task.id);

    Services.tasks.task.toggle(task.id);

    expect(Services.tasks.task.tasks.value.single.isDone, isFalse);
    expect(Logan.logs.messagesOfCurrentRun, contains('Task opened again.'));
  });

  test('the open total sums the open tasks only', () async {
    await FiberServices.startForTest();
    final service = Services.tasks.task;
    final done = service.add(title: 'Buy flowers', cost: flowers);
    service.add(title: 'Buy bread', cost: bread);
    service.add(title: 'Buy more bread', cost: bread);

    service.toggle(done.id);

    expect(service.openTotal.value, const Cost(minorUnits: 500, currencyCode: 'EUR'));
  });

  test('the open total leaves out a task in another currency', () async {
    await FiberServices.startForTest();
    final service = Services.tasks.task;
    service.add(title: 'Buy bread', cost: bread);

    service.add(
      title: 'Buy chocolate',
      cost: const Cost(minorUnits: 700, currencyCode: 'CHF'),
    );

    expect(service.openTotal.value, bread);
  });

  test('removing a task deletes its row', () async {
    final bed = await FiberServices.startForTest();
    final task = Services.tasks.task.add(title: 'Buy bread', cost: bread);

    Services.tasks.task.remove(task.id);

    expect(Services.tasks.task.tasks.value, isEmpty);
    expect(bed.database.select('SELECT id FROM services_items'), isEmpty);
  });

  test('a missing task is neither toggled nor removed', () async {
    await FiberServices.startForTest();
    final task = Services.tasks.task.add(title: 'Buy bread', cost: bread);

    Services.tasks.task.toggle(const TaskId(404));
    Services.tasks.task.remove(const TaskId(404));

    expect(Services.tasks.task.tasks.value, <Task>[task]);
  });

  test('the budget is read from the stored preferences', () async {
    final preferences = MemoryPreferencesStorage(<String, String>{'budget': '{"minor_units":9900,"currency":"CHF"}'});

    await FiberServices.startForTest(preferences: preferences);

    expect(Services.tasks.task.budget.value, const Cost(minorUnits: 9900, currencyCode: 'CHF'));
  });

  test('hiding the done tasks is kept in the preferences', () async {
    final preferences = MemoryPreferencesStorage();
    await FiberServices.startForTest(preferences: preferences);

    await Services.tasks.task.setDoneShown(false);

    expect(Services.tasks.task.isDoneShown.value, isFalse);
    expect(preferences.values['show_done'], 'false');
  });

  test('the tasks changed since a time are the ones updated after it', () async {
    await FiberServices.startForTest();
    final service = Services.tasks.task;
    final first = service.add(title: 'Buy bread', cost: bread);

    final changed = service.changedSince(first.updatedAt);

    expect(service.changedSince(null), <Task>[first]);
    expect(changed, isEmpty);
  });
}
