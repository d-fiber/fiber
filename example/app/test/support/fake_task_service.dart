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

import 'package:fiber_app/fiber_app.dart';
import 'package:services/services.dart';

final class FakeTaskService implements TaskService {
  final ObservableObject<List<Task>> storedTasks;
  final ObservableBoolean _showDone = ObservableBoolean(true);
  final ObservableObject<Cost> storedBudget = ObservableObject<Cost>(
    value: const Cost(minorUnits: 5000, currencyCode: 'EUR'),
  );
  final List<String> addedTitles = <String>[];

  FakeTaskService([List<Task> tasks = const <Task>[]])
    : storedTasks = ObservableObject<List<Task>>(value: tasks);

  @override
  Observable<List<Task>> get tasks => storedTasks.asObservable();

  @override
  Observable<bool> get showDone => _showDone.asObservable();

  @override
  Observable<Cost> get budget => storedBudget.asObservable();

  @override
  Cost get openTotal => Cost(
    minorUnits: storedTasks.value
        .where((task) => !task.isDone)
        .fold(0, (total, task) => total + task.cost.minorUnits),
    currencyCode: storedBudget.value.currencyCode,
  );

  @override
  List<Task> changedSince(DateTime? since) => storedTasks.value;

  @override
  Future<Task> add({required String title, required Cost cost}) async {
    addedTitles.add(title);
    final task = taskNamed(
      title: title,
      id: storedTasks.value.length + 1,
      cost: cost,
    );
    storedTasks.value = <Task>[...storedTasks.value, task];
    return task;
  }

  @override
  Future<void> toggle(TaskId id) async => storedTasks.value = <Task>[
    for (final task in storedTasks.value)
      if (task.id == id)
        taskNamed(
          title: task.title,
          id: id.value,
          cost: task.cost,
          isDone: !task.isDone,
        )
      else
        task,
  ];

  @override
  Future<void> remove(TaskId id) async => storedTasks.value = <Task>[
    for (final task in storedTasks.value)
      if (task.id != id) task,
  ];

  @override
  Future<void> setShowDone(bool isShown) async => _showDone.value = isShown;
}

Task taskNamed({
  required String title,
  required int id,
  Cost cost = const Cost(minorUnits: 250, currencyCode: 'EUR'),
  bool isDone = false,
}) => Task(
  id: TaskId(id),
  title: title,
  cost: cost,
  isDone: isDone,
  createdAt: _createdAt,
  updatedAt: _createdAt,
);

final DateTime _createdAt = DateTime.utc(2026, 11, 28, 9);
