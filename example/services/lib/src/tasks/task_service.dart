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
import '../../models/tasks/cost.dart';
import '../../models/tasks/task.dart';
import '../../models/tasks/task_added.dart';
import '../../models/tasks/task_completed.dart';
import '../../models/tasks/task_id.dart';
import '../../models/tasks/task_row.dart';
import '../../models/tasks/task_title_empty_error.dart';
import '../clock/clock_service.dart';

part '../../gen/log/tasks/task_service.g.dart';

const String _minorUnitsKey = 'minor_units';
const String _currencyKey = 'currency';

final PreferenceBoolean _isDoneShown = PreferenceBoolean(key: 'show_done', isOnByDefault: true);
final PreferenceObject<Cost> _budget = PreferenceObject(
  key: 'budget',
  defaultValue: const Cost(minorUnits: 5000, currencyCode: 'EUR'),
  toJson: _costToJson,
  fromJson: _costFromJson,
);

@LogMessages(tag: 'task')
abstract final class TaskLogs {
  @InfoLog('{count} tasks loaded.')
  void loaded({required int count});

  @InfoLog('Task added.')
  void added({required int tasks});

  @InfoLog('Task opened again.')
  void reopened({required TaskId id});

  @InfoLog('Task done.')
  void done({required TaskId id});

  @InfoLog('Task removed.')
  void removed({required TaskId id});
}

/// The tasks of the user, kept on the device, with what they cost.
abstract interface class TaskService {
  /// Every task, oldest first: `tasks.value` now, `tasks.stream` for each change.
  Observable<List<Task>> get tasks;

  /// Whether the list shows the tasks already done, kept between two launches.
  Observable<bool> get isDoneShown;

  /// What the user plans to spend on the open tasks, kept between two launches.
  Observable<Cost> get budget;

  /// What the open tasks cost, in the currency of [budget]: `openTotal.value` now, `openTotal.stream` for each change.
  Observable<Cost> get openTotal;

  /// The tasks changed after [since], or every task when [since] is null.
  List<Task> changedSince(DateTime? since);

  /// Adds an open task, and throws a [TaskTitleEmptyError] when [title] is blank.
  Task add({required String title, required Cost cost});

  /// Marks the task [id] done, or open again when it is done.
  void toggle(TaskId id);

  /// Removes the task [id]; an unknown id does nothing.
  void remove(TaskId id);

  /// Shows or hides the tasks already done, as [isDoneShown] reads.
  Future<void> setDoneShown(bool isShown);
}

@Service()
final class TaskServiceImpl extends ServiceImpl implements TaskService {
  final ClockService _clock;

  TaskServiceImpl(this._clock);

  final ObservableObject<List<Task>> _tasks = ObservableObject<List<Task>>(value: const <Task>[]);
  final ObservableObject<Cost> _openTotal = ObservableObject<Cost>(
    value: const Cost(minorUnits: 0, currencyCode: 'EUR'),
  );
  late final ServicesTables _database;

  @override
  Observable<List<Task>> get tasks => _tasks.toObservable();

  @override
  Observable<bool> get isDoneShown => _isDoneShown.toObservable();

  @override
  Observable<Cost> get budget => _budget.toObservable();

  @override
  Observable<Cost> get openTotal => _openTotal.toObservable();

  @override
  List<Task> changedSince(DateTime? since) {
    final rows = readRows(since);
    return rows.map(taskOf).toList();
  }

  @override
  Task add({required String title, required Cost cost}) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw TaskTitleEmptyError();
    }
    final now = readNow();
    final row = insertRow(trimmed: trimmed, cost: cost, now: now);
    reload();
    logAdded();
    trackTaskAdded(cost);
    return taskOf(row);
  }

  @override
  void toggle(TaskId id) {
    final task = findRow(id);
    if (task == null) return;
    final now = readNow();
    toggleRow(id: id, task: task, now: now);
    reload();
    if (task.isDone) {
      logReopened(id);
      return;
    }
    logDone(id);
    trackTaskCompleted(now: now, task: task);
  }

  @override
  void remove(TaskId id) {
    if (deleteRow(id) == 0) return;
    reload();
    logRemoved(id);
  }

  @override
  Future<void> setDoneShown(bool isShown) => saveIsDoneShown(isShown);

  @override
  Future<void> init() async {
    await openDatabase();
    reload();
    logLoaded();
  }

  @override
  Future<void> dispose() async {
    closeDatabase();
    await closeTasks();
    await closeOpenTotal();
  }
}

extension on TaskServiceImpl {
  void reload() {
    final rows = _database.items.order(column: (o) => o.id).get();
    _tasks.value = List<Task>.unmodifiable(rows.map(taskOf).toList());
    _openTotal.value = totalOf(_tasks.value);
  }

  Cost totalOf(List<Task> current) {
    final currencyCode = _budget.value.currencyCode;
    var minorUnits = 0;
    for (final task in current) {
      if (!task.isDone && task.cost.currencyCode == currencyCode) {
        minorUnits += task.cost.minorUnits;
      }
    }
    return Cost(minorUnits: minorUnits, currencyCode: currencyCode);
  }

  Task taskOf(TaskRow row) => Task(
    id: row.id,
    title: row.title,
    cost: Cost(minorUnits: row.costMinorUnits, currencyCode: row.costCurrency),
    isDone: row.isDone,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  List<TaskRow> readRows(DateTime? since) => since == null
      ? _database.items.order(column: (o) => o.id).get()
      : _database.items.where((o) => o.updatedAt.gt(since)).order(column: (o) => o.id).get();

  DateTime readNow() => _clock.now();

  TaskRow insertRow({required String trimmed, required Cost cost, required DateTime now}) => _database.items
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

  void logAdded() => log.task.added(tasks: _tasks.value.length);

  void trackTaskAdded(Cost cost) => analytika.track(TaskAdded(cost));

  TaskRow? findRow(TaskId id) => _database.items.find(id);

  void toggleRow({required TaskId id, required TaskRow task, required DateTime now}) =>
      _database.items.where((o) => o.id.eq(id)).update((o) => o.isDone(!task.isDone)..updatedAt(now));

  void logReopened(TaskId id) => log.task.reopened(id: id);

  void logDone(TaskId id) => log.task.done(id: id);

  void trackTaskCompleted({required DateTime now, required TaskRow task}) =>
      analytika.track(TaskCompleted(now.difference(task.createdAt)));

  int deleteRow(TaskId id) => _database.items.deleteEach([id]).orThrow();

  void logRemoved(TaskId id) => log.task.removed(id: id);

  Future<bool> saveIsDoneShown(bool isShown) => _isDoneShown.set(isShown);

  Future<void> openDatabase() async => _database = await ServicesTables.open();

  void logLoaded() => log.task.loaded(count: _tasks.value.length);

  void closeDatabase() => _database.close();

  Future<void> closeTasks() => _tasks.close();

  Future<void> closeOpenTotal() => _openTotal.close();
}

Object? _costToJson(Cost cost) => <String, Object>{_minorUnitsKey: cost.minorUnits, _currencyKey: cost.currencyCode};

Cost _costFromJson(Object json) {
  if (json is! Map<String, Object?>) {
    throw const FormatException('A budget is a JSON object.');
  }
  final minorUnits = json[_minorUnitsKey];
  final code = json[_currencyKey];
  if (minorUnits is! int || code is! String) {
    throw FormatException('No budget in $json.');
  }
  return Cost(minorUnits: minorUnits, currencyCode: code);
}
