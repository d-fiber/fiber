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

import 'package:fiber_services/fiber_services.dart';

import '../../gen/database/tables.g.dart';
import '../clock/clock_service.dart';
import '../settings/app_preferences.dart';
import 'cost.dart';
import 'task.dart';
import 'task_added.dart';
import 'task_completed.dart';
import 'task_id.dart';
import 'task_row.dart';
import 'task_service.dart';
import 'task_title_empty_error.dart';

/// The [TaskService] that keeps the tasks in the typed table of [TaskRow],
/// logs each change and records it in the analytics.
@Service()
final class TaskServiceImpl extends ServiceImpl implements TaskService {
  static const LogTag _tag = LogTag('tasks');
  final ClockService _clock;
  final ObservableObject<List<Task>> _tasks = ObservableObject<List<Task>>(
    value: const <Task>[],
  );
  late final ServicesTables _database;

  /// A service that dates the tasks with the given clock.
  TaskServiceImpl(this._clock);

  @override
  Observable<List<Task>> get tasks => _tasks.asObservable();

  @override
  Observable<bool> get showDone => AppPreferences.showDone;

  @override
  Observable<Cost> get budget => AppPreferences.budget;

  @override
  Cost get openTotal {
    final currencyCode = AppPreferences.budget.value.currencyCode;
    var minorUnits = 0;
    for (final task in _tasks.value) {
      if (!task.isDone && task.cost.currencyCode == currencyCode) {
        minorUnits += task.cost.minorUnits;
      }
    }
    return Cost(minorUnits: minorUnits, currencyCode: currencyCode);
  }

  /// Opens the table of the tasks and reads them, so the first screen
  /// shows them without waiting.
  @override
  Future<void> init() async {
    _database = await ServicesTables.open();
    _reload();
    logan.info(message: '${_tasks.value.length} tasks loaded.', tag: _tag);
  }

  @override
  List<Task> changedSince(DateTime? since) {
    final rows = since == null
        ? _database.items.order(column: (o) => o.id).get()
        : _database.items
              .where((o) => o.updatedAt.gt(since))
              .order(column: (o) => o.id)
              .get();
    return <Task>[for (final row in rows) _taskOf(row)];
  }

  @override
  Future<Task> add({required String title, required Cost cost}) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw TaskTitleEmptyError();
    }
    final now = _clock.now().toUtc();
    final row = _database.items
        .insert(
          TaskRowDraft(
            title: trimmed,
            costMinorUnits: cost.minorUnits,
            costCurrency: cost.currencyCode,
            createdAt: now,
            updatedAt: now,
          ),
        )
        .orThrow();
    _reload();
    logan.info(
      message: 'Task added.',
      tag: _tag,
      data: {'tasks': _tasks.value.length},
    );
    analytika.track(TaskAdded(cost));
    return _taskOf(row);
  }

  @override
  Future<void> toggle(TaskId id) async {
    final task = _database.items.find(id);
    if (task == null) return;
    final now = _clock.now().toUtc();
    _database.items
        .where((o) => o.id.eq(id))
        .update((o) => o.isDone(!task.isDone)..updatedAt(now));
    _reload();
    if (task.isDone) {
      logan.info(message: 'Task opened again.', tag: _tag);
      return;
    }
    logan.info(message: 'Task done.', tag: _tag);
    analytika.track(TaskCompleted(now.difference(task.createdAt)));
  }

  @override
  Future<void> remove(TaskId id) async {
    if (_database.items.deleteEach([id]).orThrow() == 0) return;
    _reload();
    logan.info(message: 'Task removed.', tag: _tag);
  }

  @override
  Future<void> setShowDone(bool isShown) =>
      AppPreferences.showDone.set(isShown);

  /// Closes the table of the tasks and the list.
  @override
  Future<void> dispose() async {
    _database.close();
    await _tasks.close();
  }

  void _reload() {
    final rows = _database.items.order(column: (o) => o.id).get();
    _tasks.value = List<Task>.unmodifiable(<Task>[
      for (final row in rows) _taskOf(row),
    ]);
  }

  static Task _taskOf(TaskRow row) => Task(
    id: row.id,
    title: row.title,
    cost: Cost(minorUnits: row.costMinorUnits, currencyCode: row.costCurrency),
    isDone: row.isDone,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
