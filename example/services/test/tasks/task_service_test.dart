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
import 'package:services/models/tasks/task_change.dart';
import 'package:services/services.dart';
import 'package:services/src/tasks/task_service.dart';

import '../support/services_bed.dart';

void main() {
  test('the tasks start empty with the default budget and the seeded projects', () async {
    // Act
    await startServices();

    // Assert
    final service = Services.tasks.task;
    expect(service.tasks.value, isEmpty);
    expect(service.budget.value, const Cost(minorUnits: 5000, currencyCode: 'EUR'));
    expect(service.projects.value.map((project) => project.name), <String>['Inbox', 'Home', 'Work']);
    expect(Logan.logs.messagesOfCurrentRun, contains('0 tasks loaded, 0 in the trash.'));
  });

  test('an added task is kept in the database, logged, recorded and announced', () async {
    // Arrange
    final bed = await startServices();
    final changes = FakeEvents.tasks.taskChanged.record();

    // Act
    final task = Services.tasks.task.add(const TaskDraft(title: '  Buy bread ', cost: bread));

    // Assert
    expect(task.title, 'Buy bread');
    expect(Services.tasks.task.tasks.value, <Task>[task]);
    final rows = bed.database.select('SELECT title, cost_minor_units, priority FROM services_items');
    expect(rows.single['title'], 'Buy bread');
    expect(rows.single['priority'], 'normal');
    expect(Logan.logs.messagesOfCurrentRun, contains('Task added.'));
    expect(Services.analytika.task.added.sent, [
      const TaskAddedSent(priority: TaskPriority.normal, costMinorUnits: 250),
    ]);
    expect(changes.single.change, TaskChange.added);
  });

  test('a blank title throws a TaskTitleEmptyError and adds nothing', () async {
    // Arrange
    await startServices();

    // Act
    Task add() => Services.tasks.task.add(const TaskDraft(title: '   ', cost: bread));

    // Assert
    expect(add, throwsA(isA<TaskTitleEmptyError>()));
    expect(Services.tasks.task.tasks.value, isEmpty);
  });

  test('a task added to a project counts in its open tasks', () async {
    // Arrange
    await startServices();
    final home = Services.tasks.task.projects.value[1];

    // Act
    Services.tasks.task.add(TaskDraft(title: 'Buy flowers', cost: flowers, projectId: home.id));

    // Assert
    final project = Services.tasks.task.projects.value[1];
    expect(project.openTasks, 1);
    expect(project.openCost, flowers);
  });

  test('a new project is listed after the seeded ones', () async {
    // Arrange
    await startServices();

    // Act
    final id = Services.tasks.task.addProject(name: 'Garden', color: ProjectColor.coral);

    // Assert
    expect(Services.tasks.task.projects.value.last.id, id);
    expect(Services.tasks.task.projects.value.last.name, 'Garden');
  });

  test('an edited task keeps its id and takes the new values', () async {
    // Arrange
    await startServices();
    final task = Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));

    // Act
    Services.tasks.task.edit(
      id: task.id,
      draft: const TaskDraft(title: 'Buy rye bread', cost: bread, priority: TaskPriority.high),
    );

    // Assert
    final edited = Services.tasks.task.taskOf(task.id);
    expect(edited?.title, 'Buy rye bread');
    expect(edited?.priority, TaskPriority.high);
  });

  test('toggling a task marks it done, records it, and toggling again opens it', () async {
    // Arrange
    await startServices();
    final task = Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));

    // Act
    Services.tasks.task.toggle(task.id);
    final isDone = Services.tasks.task.tasks.value.single.isDone;
    Services.tasks.task.toggle(task.id);

    // Assert
    expect(isDone, isTrue);
    expect(Services.tasks.task.tasks.value.single.isDone, isFalse);
    expect(Services.analytika.task.completed.sent, [const TaskCompletedSent(openForMinutes: 0)]);
    expect(Logan.logs.messagesOfCurrentRun, containsAll(<String>['Task done.', 'Task opened again.']));
  });

  test('the done tasks are hidden once the preference says so', () async {
    // Arrange
    final preferences = MemoryPreferencesStorage();
    await startServices(preferences: preferences);
    final done = Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));
    Services.tasks.task.add(const TaskDraft(title: 'Buy flowers', cost: flowers));
    Services.tasks.task.toggle(done.id);

    // Act
    await Services.tasks.task.setDoneShown(false);

    // Assert
    expect(Services.tasks.task.tasks.value.map((task) => task.title), <String>['Buy flowers']);
    expect(preferences.values['show_done'], 'false');
  });

  test('the tasks are ordered by priority once asked', () async {
    // Arrange
    await startServices();
    Services.tasks.task.add(const TaskDraft(title: 'Later', cost: bread, priority: TaskPriority.low));
    Services.tasks.task.add(const TaskDraft(title: 'Now', cost: bread, priority: TaskPriority.high));

    // Act
    await Services.tasks.task.setSort(TaskSort.priorityFirst);

    // Assert
    expect(Services.tasks.task.tasks.value.map((task) => task.title), <String>['Now', 'Later']);
  });

  test('the search finds a word of the note, whatever its accents, and keeps the text searched', () async {
    // Arrange
    await startServices();
    Services.tasks.task.add(const TaskDraft(title: 'Shopping', note: 'Crème fraîche', cost: bread));
    Services.tasks.task.add(const TaskDraft(title: 'Garage', cost: flowers));

    // Act
    final found = Services.tasks.task.search('creme');
    await Jobs.idle;

    // Assert
    expect(found.single.title, 'Shopping');
    expect(Services.tasks.task.recentSearches.value, <String>['creme']);
  });

  test('the open total sums the open tasks of the currency of the budget', () async {
    // Arrange
    await startServices();
    final service = Services.tasks.task;
    final done = service.add(const TaskDraft(title: 'Buy flowers', cost: flowers));
    service.add(const TaskDraft(title: 'Buy bread', cost: bread));
    service.add(
      const TaskDraft(
        title: 'Buy chocolate',
        cost: Cost(minorUnits: 700, currencyCode: 'CHF'),
      ),
    );

    // Act
    service.toggle(done.id);

    // Assert
    expect(service.openTotal.value, bread);
  });

  test('going past the share of the budget warns once in the logs and the analytics', () async {
    // Arrange
    await startServices();
    await Services.tasks.task.setBudget(const Cost(minorUnits: 1000, currencyCode: 'EUR'));

    // Act
    Services.tasks.task.add(const TaskDraft(title: 'Buy flowers', cost: flowers));
    Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));

    // Assert
    expect(Services.tasks.task.isOverBudget.value, isTrue);
    expect(Services.analytika.task.budgetExceeded.sent, [const TaskBudgetExceededSent(overMinorUnits: 400)]);
  });

  test('the budget is read from the stored preferences', () async {
    // Arrange
    final preferences = MemoryPreferencesStorage(<String, String>{'budget': '{"minor_units":9900,"currency":"CHF"}'});

    // Act
    await startServices(preferences: preferences);

    // Assert
    expect(Services.tasks.task.budget.value, const Cost(minorUnits: 9900, currencyCode: 'CHF'));
  });

  test('a trashed task waits in the trash with its purge job queued', () async {
    // Arrange
    await startServices();
    final task = Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));

    // Act
    await Services.tasks.task.trash(task.id);

    // Assert
    expect(Services.tasks.task.tasks.value, isEmpty);
    expect(Services.tasks.task.trashed.value.single.id, task.id);
    expect(Jobs.latest(JobKey('purge:${task.id.value}')).value?.state, JobState.queued);
    expect(Services.analytika.task.trashed.sent, hasLength(1));
  });

  test('a restored task leaves the trash and its purge job is cancelled', () async {
    // Arrange
    await startServices();
    final task = Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));
    await Services.tasks.task.trash(task.id);

    // Act
    await Services.tasks.task.restore(task.id);

    // Assert
    expect(Services.tasks.task.tasks.value.single.id, task.id);
    expect(Services.tasks.task.trashed.value, isEmpty);
    expect(Jobs.latest(JobKey('purge:${task.id.value}')).value?.state, JobState.cancelled);
  });

  test('a purge deletes the row for good, and an unknown id does nothing', () async {
    // Arrange
    final bed = await startServices();
    final task = Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));

    // Act
    Services.tasks.task.purge(task.id);
    Services.tasks.task.purge(const TaskId(404));

    // Assert
    expect(bed.database.select('SELECT id FROM services_items'), isEmpty);
    expect(Logan.logs.messagesOfCurrentRun, contains('Task deleted for good.'));
  });

  test('the purge job of a trashed task deletes it when it runs', () async {
    // Arrange
    final bed = await startServices();
    final task = Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));

    // Act
    await Jobs.enqueue(task: PurgeTask(task.id));
    await Jobs.idle;

    // Assert
    expect(bed.database.select('SELECT id FROM services_items'), isEmpty);
  });

  test('a snapshot replaced in place of the tasks keeps their projects by name', () async {
    // Arrange
    await startServices();
    final home = Services.tasks.task.projects.value[1];
    Services.tasks.task.add(TaskDraft(title: 'Buy flowers', cost: flowers, projectId: home.id));
    final snapshot = Services.tasks.task.snapshot();
    Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));

    // Act
    Services.tasks.task.replace(snapshot);

    // Assert
    expect(Services.tasks.task.tasks.value.single.title, 'Buy flowers');
    expect(Services.tasks.task.tasks.value.single.projectId, home.id);
  });

  test('the tasks changed since a time are the ones updated after it', () async {
    // Arrange
    await startServices();
    final first = Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));

    // Act
    final changed = Services.tasks.task.changedSince(first.updatedAt);

    // Assert
    expect(Services.tasks.task.changedSince(null), <Task>[first]);
    expect(changed, isEmpty);
  });

  test('the funnel counts the tasks added then done', () async {
    // Arrange
    await startServices();
    final task = Services.tasks.task.add(const TaskDraft(title: 'Buy bread', cost: bread));
    Services.tasks.task.add(const TaskDraft(title: 'Buy flowers', cost: flowers));

    // Act
    Services.tasks.task.toggle(task.id);

    // Assert
    expect(Services.tasks.task.completedThisWeek.value, 1);
    expect(Services.tasks.task.completionFunnel.value.steps, hasLength(2));
  });
}
