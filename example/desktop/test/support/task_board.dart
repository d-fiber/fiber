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

final class TaskBoard {
  final ObservableObject<List<Task>> tasks;
  final ObservableBoolean isDoneShown = ObservableBoolean(true);
  final ObservableObject<Cost> budget = ObservableObject<Cost>(
    value: const Cost(minorUnits: 5000, currencyCode: 'EUR'),
  );
  final List<String> addedTitles = <String>[];

  TaskBoard([List<Task> tasks = const <Task>[]]) : tasks = ObservableObject<List<Task>>(value: tasks);

  TaskService get service => FakeTaskService(
    tasks: tasks.observable(),
    isDoneShown: isDoneShown.observable(),
    budget: budget.observable(),
    openTotal: tasks.observable().map((_) => _openTotal()),
    changedSince: (_) => tasks.value,
    add: _add,
    toggle: _toggle,
    trash: _trash,
    setDoneShown: (isShown) async => isDoneShown.value = isShown,
  );

  Cost _openTotal() => Cost(
    minorUnits: tasks.value.where((task) => !task.isDone).fold(0, (total, task) => total + task.cost.minorUnits),
    currencyCode: budget.value.currencyCode,
  );

  Task _add(TaskDraft draft) {
    addedTitles.add(draft.title);
    final task = taskNamed(title: draft.title, id: tasks.value.length + 1, cost: draft.cost);
    tasks.value = <Task>[...tasks.value, task];
    return task;
  }

  void _toggle(TaskId id) => tasks.value = <Task>[
    for (final task in tasks.value)
      if (task.id == id) taskNamed(title: task.title, id: id.value, cost: task.cost, isDone: !task.isDone) else task,
  ];

  Future<void> _trash(TaskId id) async => tasks.value = <Task>[
    for (final task in tasks.value)
      if (task.id != id) task,
  ];
}

Task taskNamed({
  required String title,
  required int id,
  Cost cost = const Cost(minorUnits: 250, currencyCode: 'EUR'),
  bool isDone = false,
}) => Task(
  id: TaskId(id),
  title: title,
  note: '',
  cost: cost,
  priority: TaskPriority.normal,
  isDone: isDone,
  createdAt: _createdAt,
  updatedAt: _createdAt,
);

final DateTime _createdAt = DateTime.utc(2026, 11, 28, 9);
