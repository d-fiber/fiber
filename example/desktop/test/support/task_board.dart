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
import 'package:services/testing.dart' show Funnel, FunnelStep, FunnelStepReport;

final class TaskBoard {
  final ObservableObject<List<Task>> tasks;
  final ObservableObject<List<Task>> trashed = ObservableObject<List<Task>>(value: const <Task>[]);
  final ObservableObject<List<Project>> projects = ObservableObject<List<Project>>(value: defaultProjects);
  final ObservableBoolean isDoneShown = ObservableBoolean(true);
  final ObservableObject<TaskSort> sort = ObservableObject<TaskSort>(value: TaskSort.oldestFirst);
  final ObservableObject<Cost> budget = ObservableObject<Cost>(
    value: const Cost(minorUnits: 5000, currencyCode: 'EUR'),
  );
  final ObservableObject<List<String>> recentSearches = ObservableObject<List<String>>(value: const <String>[]);
  final ObservableInt completedThisWeek = ObservableInt(value: 0);
  final ObservableObject<FunnelReport> completionFunnel = ObservableObject<FunnelReport>(
    value: const FunnelReport(
      funnel: Funnel(steps: <FunnelStep>[]),
      sessions: 0,
      steps: <FunnelStepReport>[],
    ),
  );
  final ObservableObjectOrNull<Duration> timeToFirstCompletion = ObservableObjectOrNull<Duration>();
  final List<String> addedTitles = <String>[];
  final List<TaskDraft> edits = <TaskDraft>[];

  TaskBoard([List<Task> tasks = const <Task>[]]) : tasks = ObservableObject<List<Task>>(value: tasks);

  TaskService get service => FakeTaskService(
    tasks: tasks.observable(),
    trashed: trashed.observable(),
    projects: projects.observable(),
    isDoneShown: isDoneShown.observable(),
    sort: sort.observable(),
    budget: budget.observable(),
    openTotal: tasks.observable().map((_) => _openTotal()),
    isOverBudget: tasks.observable().map((_) => _openTotal().minorUnits > budget.value.minorUnits),
    recentSearches: recentSearches.observable(),
    completedThisWeek: completedThisWeek.observable(),
    completionFunnel: completionFunnel.observable(),
    timeToFirstCompletion: timeToFirstCompletion.observable(),
    search: _search,
    taskOf: (id) => tasks.value.where((task) => task.id == id).firstOrNull,
    changedSince: (_) => tasks.value,
    add: _add,
    edit: _edit,
    toggle: _toggle,
    trash: _trash,
    restore: _restore,
    setDoneShown: (isShown) async => isDoneShown.value = isShown,
    setSort: (order) async => sort.value = order,
    clearRecentSearches: () async => recentSearches.value = const <String>[],
  );

  Cost _openTotal() => Cost(
    minorUnits: tasks.value.where((task) => !task.isDone).fold(0, (total, task) => total + task.cost.minorUnits),
    currencyCode: budget.value.currencyCode,
  );

  List<Task> _search(String text) {
    recentSearches.value = <String>[text, ...recentSearches.value.where((searched) => searched != text)];
    return tasks.value.where((task) => task.title.toLowerCase().contains(text.toLowerCase())).toList();
  }

  Task _add(TaskDraft draft) {
    addedTitles.add(draft.title);
    final task = taskNamed(title: draft.title, id: tasks.value.length + 1, cost: draft.cost);
    tasks.value = <Task>[...tasks.value, task];
    return task;
  }

  void _edit({required TaskId id, required TaskDraft draft}) {
    edits.add(draft);
    tasks.value = <Task>[
      for (final task in tasks.value)
        if (task.id == id) taskNamed(title: draft.title, id: id.value, cost: draft.cost) else task,
    ];
  }

  void _toggle(TaskId id) => tasks.value = <Task>[
    for (final task in tasks.value)
      if (task.id == id) taskNamed(title: task.title, id: id.value, cost: task.cost, isDone: !task.isDone) else task,
  ];

  Future<void> _trash(TaskId id) async {
    trashed.value = <Task>[...trashed.value, ...tasks.value.where((task) => task.id == id)];
    tasks.value = <Task>[
      for (final task in tasks.value)
        if (task.id != id) task,
    ];
  }

  Future<void> _restore(TaskId id) async {
    tasks.value = <Task>[...tasks.value, ...trashed.value.where((task) => task.id == id)];
    trashed.value = <Task>[
      for (final task in trashed.value)
        if (task.id != id) task,
    ];
  }
}

const List<Project> defaultProjects = <Project>[
  Project(
    id: ProjectId(1),
    name: 'Inbox',
    color: ProjectColor.slate,
    openTasks: 0,
    openCost: Cost(minorUnits: 0, currencyCode: 'EUR'),
  ),
  Project(
    id: ProjectId(2),
    name: 'Home',
    color: ProjectColor.mint,
    openTasks: 0,
    openCost: Cost(minorUnits: 0, currencyCode: 'EUR'),
  ),
];

Task taskNamed({
  required String title,
  required int id,
  Cost cost = const Cost(minorUnits: 250, currencyCode: 'EUR'),
  bool isDone = false,
  ProjectId? projectId,
  TaskPriority priority = TaskPriority.normal,
}) => Task(
  id: TaskId(id),
  title: title,
  note: '',
  cost: cost,
  priority: priority,
  projectId: projectId,
  isDone: isDone,
  createdAt: _createdAt,
  updatedAt: _createdAt,
);

final DateTime _createdAt = DateTime.utc(2026, 11, 28, 9);
