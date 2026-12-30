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

import 'dart:async';

import 'package:fiber_app_services/fiber_app_services.dart';

import '../../gen/database/tables.g.dart';
import '../../gen/events/events.g.dart';
import '../../models/config/configuration.dart';
import '../../models/tasks/cost.dart';
import '../../models/tasks/project.dart';
import '../../models/tasks/project_color.dart';
import '../../models/tasks/project_id.dart';
import '../../models/tasks/project_row.dart';
import '../../models/tasks/project_total_row.dart';
import '../../models/tasks/task.dart';
import '../../models/tasks/task_change.dart';
import '../../models/tasks/task_draft.dart';
import '../../models/tasks/task_id.dart';
import '../../models/tasks/task_priority.dart';
import '../../models/tasks/task_row.dart';
import '../../models/tasks/task_snapshot.dart';
import '../../models/tasks/task_sort.dart';
import '../../models/tasks/task_title_empty_error.dart';
import '../clock/clock_service.dart';

part '../../gen/analytika/tasks/task_service.g.dart';
part '../../gen/events/tasks/task_service.g.dart';
part '../../gen/jobs/tasks/task_service.g.dart';
part '../../gen/log/tasks/task_service.g.dart';

const int _searchLimit = 20;
const int _recentSearchesKept = 5;
const Duration _week = Duration(days: 7);

final PreferenceBoolean _isDoneShown = PreferenceBoolean(key: 'show_done', isOnByDefault: true);
final PreferenceEnumeration<TaskSort> _sort = PreferenceEnumeration(
  key: 'task_sort',
  values: TaskSort.values,
  defaultValue: TaskSort.oldestFirst,
);
final PreferenceObject<Cost> _budget = PreferenceObject(
  key: 'budget',
  defaultValue: const Cost(minorUnits: 5000, currencyCode: 'EUR'),
);
final PreferenceDouble _budgetAlertRatio = PreferenceDouble(
  key: 'budget_alert_ratio',
  defaultValue: 0.8,
  min: 0.1,
  max: 1,
);
final PreferenceStringList _recentSearches = PreferenceStringList(key: 'recent_searches');

@Log(tag: 'task')
abstract final class TaskLogs {
  @DebugLog('{count} tasks loaded, {trashed} in the trash.')
  void loaded({required int count, required int trashed});

  @InfoLog('Task added.')
  void added({required TaskId id});

  @InfoLog('Task edited.')
  void edited({required TaskId id});

  @InfoLog('Task opened again.')
  void reopened({required TaskId id});

  @InfoLog('Task done.')
  void done({required TaskId id});

  @InfoLog('Task moved to the trash.')
  void trashed({required TaskId id});

  @InfoLog('Task taken back from the trash.')
  void restored({required TaskId id});

  @InfoLog('Task deleted for good.')
  void purged({required TaskId id});

  @InfoLog('{count} tasks restored from a backup.')
  void replaced({required int count});

  @WarningLog('The open tasks cost {openMinorUnits}, over {ratio} of the budget.')
  void budgetExceeded({required int openMinorUnits, required double ratio});
}

@Analytics(tag: 'task')
abstract final class TaskAnalytics {
  @Track()
  void added({required TaskPriority priority, required int costMinorUnits});

  @Track()
  void completed({required int openForMinutes});

  @Track()
  void trashed();

  @Track()
  void restored();

  @Track()
  void budgetExceeded({required int overMinorUnits});
}

@Job(name: 'purge_task')
final class PurgeTask extends JobTask {
  final TaskId taskId;

  const PurgeTask(this.taskId);

  @override
  JobPriority get priority => JobPriority.low;

  @override
  JobKey get unique => JobKey('purge:${taskId.value}');

  @override
  Future<JobOutcome> run(JobContext context) async {
    context.service<TaskService>().purge(taskId);
    return const JobOutcome.done();
  }
}

@Event('task_changed')
final class TaskChanged {
  final TaskId id;
  final TaskChange change;

  const TaskChanged({required this.id, required this.change});
}

/// The tasks of the user and their projects, kept in the database of the device, with what they cost.
abstract interface class TaskService {
  /// The tasks out of the trash, in the order of [sort], without the done ones when [isDoneShown] is false.
  Observable<List<Task>> get tasks;

  /// The tasks in the trash, deleted for good a few seconds after they were trashed unless restored.
  Observable<List<Task>> get trashed;

  /// The projects, with how many open tasks each holds and what they cost.
  Observable<List<Project>> get projects;

  /// Whether the list shows the tasks already done, kept between two launches.
  Observable<bool> get isDoneShown;

  /// The order of [tasks], kept between two launches.
  Observable<TaskSort> get sort;

  /// What the user plans to spend on the open tasks, kept between two launches.
  Observable<Cost> get budget;

  /// The share of [budget], from 0.1 to 1, past which [isOverBudget] turns true.
  Observable<double> get budgetAlertRatio;

  /// What the open tasks cost, in the currency of [budget].
  Observable<Cost> get openTotal;

  /// Whether [openTotal] went past [budgetAlertRatio] of [budget].
  Observable<bool> get isOverBudget;

  /// The last texts searched, the newest first.
  Observable<List<String>> get recentSearches;

  /// How many tasks were done in the last seven days.
  Observable<int> get completedThisWeek;

  /// How many of the tasks added were done, step by step.
  Observable<FunnelReport> get completionFunnel;

  /// The time from the first launch to the first task done, or null before it.
  Observable<Duration?> get timeToFirstCompletion;

  /// The tasks out of the trash whose title or note match [text], the best match first.
  List<Task> search(String text);

  /// The task [id], or null when there is none.
  Task? taskOf(TaskId id);

  /// The tasks changed after [since], or every task when [since] is null.
  List<Task> changedSince(DateTime? since);

  /// The task [id] as plain values, to send it, or null when it is gone.
  TaskSnapshot? snapshotOf(TaskId id);

  /// Every task out of the trash as plain values, to back them up or send them.
  List<TaskSnapshot> snapshot();

  /// Adds an open task, and throws a [TaskTitleEmptyError] when its title is blank.
  Task add(TaskDraft draft);

  /// Adds a project named [name], and gives its id.
  ProjectId addProject({required String name, required ProjectColor color});

  /// Changes the task [id] to [draft], and throws a [TaskTitleEmptyError] when its title is blank.
  void edit({required TaskId id, required TaskDraft draft});

  /// Marks the task [id] done, or open again when it is done; an unknown id does nothing.
  void toggle(TaskId id);

  /// Moves the task [id] to the trash, from where it is deleted for good unless restored in time.
  Future<void> trash(TaskId id);

  /// Takes the task [id] back from the trash before it is deleted for good.
  Future<void> restore(TaskId id);

  /// Deletes the task [id] for good, from the trash or not.
  void purge(TaskId id);

  /// Puts [tasks] in place of every task, as a backup restores them.
  void replace(List<TaskSnapshot> tasks);

  /// Shows or hides the tasks already done, as [isDoneShown] reads.
  Future<void> setDoneShown(bool isShown);

  /// Orders the tasks by [order], as [sort] reads.
  Future<void> setSort(TaskSort order);

  /// Changes what the user plans to spend, as [budget] reads.
  Future<void> setBudget(Cost cost);

  /// Changes the share of the budget past which it is exceeded, as [budgetAlertRatio] reads.
  Future<void> setBudgetAlertRatio(double ratio);

  /// Forgets the texts searched.
  Future<void> clearRecentSearches();
}

@Service()
final class TaskServiceImpl extends ServiceImpl implements TaskService {
  final ClockService _clock;

  TaskServiceImpl(this._clock);

  final ObservableObject<List<Task>> _tasks = ObservableObject<List<Task>>(value: const <Task>[]);
  final ObservableObject<List<Task>> _trashed = ObservableObject<List<Task>>(value: const <Task>[]);
  final ObservableObject<List<Project>> _projects = ObservableObject<List<Project>>(value: const <Project>[]);
  final ObservableObject<Cost> _openTotal = ObservableObject<Cost>(
    value: const Cost(minorUnits: 0, currencyCode: 'EUR'),
  );
  final ObservableBoolean _isOverBudget = ObservableBoolean();
  late final ServicesTables _database;

  @override
  Observable<List<Task>> get tasks => _tasks.observable();

  @override
  Observable<List<Task>> get trashed => _trashed.observable();

  @override
  Observable<List<Project>> get projects => _projects.observable();

  @override
  Observable<bool> get isDoneShown => _isDoneShown.observable();

  @override
  Observable<TaskSort> get sort => _sort.observable();

  @override
  Observable<Cost> get budget => _budget.observable();

  @override
  Observable<double> get budgetAlertRatio => _budgetAlertRatio.observable();

  @override
  Observable<Cost> get openTotal => _openTotal.observable();

  @override
  Observable<bool> get isOverBudget => _isOverBudget.observable();

  @override
  Observable<List<String>> get recentSearches => _recentSearches.observable();

  @override
  Observable<int> get completedThisWeek => readCompletedThisWeek();

  @override
  Observable<FunnelReport> get completionFunnel => readCompletionFunnel();

  @override
  Observable<Duration?> get timeToFirstCompletion => readTimeToFirstCompletion();

  @override
  List<Task> search(String text) {
    final found = searchRows(text);
    analytika.searched(queryLength: text.length, resultCount: found.length);
    return found;
  }

  @override
  Task? taskOf(TaskId id) => readTask(id);

  @override
  List<Task> changedSince(DateTime? since) => readChangedSince(since);

  @override
  TaskSnapshot? snapshotOf(TaskId id) => readSnapshotOf(id);

  @override
  List<TaskSnapshot> snapshot() => readSnapshot();

  @override
  Task add(TaskDraft draft) {
    final title = draft.title.trim();
    if (title.isEmpty) throw TaskTitleEmptyError();
    final row = insertRow(title: title, draft: draft);
    reload();
    log.task.added(id: row.id);
    trackAdded(draft);
    sendTaskChanged(id: row.id, change: TaskChange.added);
    return taskOfRow(row);
  }

  @override
  ProjectId addProject({required String name, required ProjectColor color}) {
    final id = insertProject(name: name, color: color);
    reload();
    return id;
  }

  @override
  void edit({required TaskId id, required TaskDraft draft}) {
    final title = draft.title.trim();
    if (title.isEmpty) throw TaskTitleEmptyError();
    updateRow(id: id, title: title, draft: draft);
    reload();
    log.task.edited(id: id);
    sendTaskChanged(id: id, change: TaskChange.edited);
  }

  @override
  void toggle(TaskId id) {
    final row = findRow(id);
    if (row == null) return;
    toggleRow(row);
    reload();
    trackToggled(row);
  }

  @override
  Future<void> trash(TaskId id) async {
    if (!canTrash(id)) return;
    setTrashed(id: id, isTrashed: true);
    reload();
    await enqueuePurgeTask(id);
    log.task.trashed(id: id);
    trackTrashed();
    sendTaskChanged(id: id, change: TaskChange.trashed);
  }

  @override
  Future<void> restore(TaskId id) async {
    await cancelPurge(id);
    setTrashed(id: id, isTrashed: false);
    reload();
    log.task.restored(id: id);
    trackRestored();
    sendTaskChanged(id: id, change: TaskChange.restored);
  }

  @override
  void purge(TaskId id) {
    if (deleteRow(id) == 0) return;
    reload();
    log.task.purged(id: id);
    sendTaskChanged(id: id, change: TaskChange.purged);
  }

  @override
  void replace(List<TaskSnapshot> tasks) {
    replaceRows(tasks);
    reload();
    logReplaced();
  }

  @override
  Future<void> setDoneShown(bool isShown) async {
    await saveIsDoneShown(isShown);
    reload();
  }

  @override
  Future<void> setSort(TaskSort order) async {
    await saveSort(order);
    reload();
  }

  @override
  Future<void> setBudget(Cost cost) async {
    await saveBudget(cost);
    reload();
  }

  @override
  Future<void> setBudgetAlertRatio(double ratio) async {
    await saveBudgetAlertRatio(ratio);
    reload();
  }

  @override
  Future<void> clearRecentSearches() => resetRecentSearches();

  @override
  Future<void> initialize() async {
    await initializeDatabase();
    reload();
    logLoaded();
  }
}

extension on TaskServiceImpl {
  AnalytikaObservable<int> readCompletedThisWeek() => analytika.task.completed.countSince(_week);

  AnalytikaFunnel readCompletionFunnel() =>
      analytika.funnel(steps: <AnalytikaTrack>[analytika.task.added, analytika.task.completed]);

  AnalytikaObservable<Duration?> readTimeToFirstCompletion() => analytika.task.completed.timeToFirst;

  List<Task> searchRows(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const <Task>[];
    unawaited(saveRecentSearches(trimmed));
    final rows = _database.items.search(trimmed).where((o) => o.isTrashed.eq(false)).limit(_searchLimit).get();
    return rows.map(taskOfRow).toList();
  }

  Future<bool> saveRecentSearches(String text) => _recentSearches.update(
    (searches) => <String>[text, ...searches.where((searched) => searched != text)].take(_recentSearchesKept).toList(),
  );

  Task taskOfRow(TaskRow row) => Task(
    id: row.id,
    title: row.title,
    note: row.note,
    cost: Cost(minorUnits: row.costMinorUnits, currencyCode: row.costCurrency),
    priority: row.priority,
    projectId: row.project?.id,
    dueAt: row.dueAt,
    isDone: row.isDone,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  Task? readTask(TaskId id) {
    final row = findRow(id);
    return row == null ? null : taskOfRow(row);
  }

  TaskRow? findRow(TaskId id) => _database.items.key(id).get();

  List<Task> readChangedSince(DateTime? since) {
    final rows = since == null
        ? _database.items.order(column: (o) => o.id).get()
        : _database.items.where((o) => o.updatedAt.gt(since)).order(column: (o) => o.id).get();
    return rows.map(taskOfRow).toList();
  }

  TaskSnapshot? readSnapshotOf(TaskId id) {
    final row = findRow(id);
    return row == null ? null : snapshotOfRow(row);
  }

  TaskSnapshot snapshotOfRow(TaskRow row) => TaskSnapshot(
    title: row.title,
    note: row.note,
    cost: Cost(minorUnits: row.costMinorUnits, currencyCode: row.costCurrency),
    priority: row.priority,
    project: row.project?.name,
    dueAt: row.dueAt,
    isDone: row.isDone,
    createdAt: row.createdAt,
  );

  List<TaskSnapshot> readSnapshot() {
    final rows = _database.items.where((o) => o.isTrashed.eq(false)).order(column: (o) => o.id).get();
    return rows.map(snapshotOfRow).toList();
  }

  TaskRow insertRow({required String title, required TaskDraft draft}) {
    final now = _clock.now();
    final projectId = draft.projectId;
    return _database.items
        .insert(
          TaskRowDraft(
            title: title,
            note: draft.note.trim(),
            costMinorUnits: draft.cost.minorUnits,
            costCurrency: draft.cost.currencyCode,
            priority: draft.priority,
            project: projectId == null ? null : _database.projects.key(projectId).get(),
            dueAt: draft.dueAt,
            createdAt: now,
            updatedAt: now,
          ),
        )
        .orThrow();
  }

  void reload() {
    final rows = _database.items.order(column: (o) => o.id).get();
    final live = rows.where((row) => !row.isTrashed).map(taskOfRow).toList();
    final shown = _isDoneShown.value ? live : live.where((task) => !task.isDone).toList();
    _tasks.value = List<Task>.unmodifiable(sortedOf(shown));
    _trashed.value = List<Task>.unmodifiable(rows.where((row) => row.isTrashed).map(taskOfRow).toList());
    _openTotal.value = totalOf(live);
    _projects.value = List<Project>.unmodifiable(readProjects());
    checkBudget();
  }

  List<Task> sortedOf(List<Task> shown) {
    final sorted = List<Task>.of(shown);
    switch (_sort.value) {
      case TaskSort.oldestFirst:
        sorted.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case TaskSort.newestFirst:
        sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case TaskSort.priorityFirst:
        sorted.sort((a, b) => b.priority.index.compareTo(a.priority.index));
      case TaskSort.dueFirst:
        sorted.sort(compareDue);
    }
    return sorted;
  }

  int compareDue(Task a, Task b) {
    final first = a.dueAt;
    final second = b.dueAt;
    if (first == null) return second == null ? 0 : 1;
    if (second == null) return -1;
    return first.compareTo(second);
  }

  Cost totalOf(List<Task> live) {
    final currencyCode = _budget.value.currencyCode;
    var minorUnits = 0;
    for (final task in live) {
      if (!task.isDone && task.cost.currencyCode == currencyCode) {
        minorUnits += task.cost.minorUnits;
      }
    }
    return Cost(minorUnits: minorUnits, currencyCode: currencyCode);
  }

  List<Project> readProjects() {
    final totals = <int, ProjectTotalRow>{
      for (final total in _database.projectTotals.all.get()) total.projectId: total,
    };
    final currencyCode = _budget.value.currencyCode;
    return _database.projects
        .order(column: (o) => o.id)
        .get()
        .map((row) => projectOf(row: row, total: totals[row.id.value], currencyCode: currencyCode))
        .toList();
  }

  Project projectOf({required ProjectRow row, required ProjectTotalRow? total, required String currencyCode}) =>
      Project(
        id: row.id,
        name: row.name,
        color: row.color,
        openTasks: total?.openTasks ?? 0,
        openCost: Cost(minorUnits: total?.openMinorUnits ?? 0, currencyCode: currencyCode),
      );

  void checkBudget() {
    final limit = (_budget.value.minorUnits * _budgetAlertRatio.value).round();
    final isOver = _openTotal.value.minorUnits > limit;
    if (isOver && !_isOverBudget.value) {
      log.task.budgetExceeded(openMinorUnits: _openTotal.value.minorUnits, ratio: _budgetAlertRatio.value);
      analytika.task.budgetExceeded(overMinorUnits: _openTotal.value.minorUnits - limit);
    }
    _isOverBudget.value = isOver;
  }

  void trackAdded(TaskDraft draft) =>
      analytika.task.added(priority: draft.priority, costMinorUnits: draft.cost.minorUnits);

  void sendTaskChanged({required TaskId id, required TaskChange change}) =>
      events.tasks.taskChanged.send(TaskChanged(id: id, change: change));

  ProjectId insertProject({required String name, required ProjectColor color}) =>
      _database.projects.insert(ProjectRowDraft(name: name.trim(), color: color)).orThrow().id;

  void updateRow({required TaskId id, required String title, required TaskDraft draft}) {
    final projectId = draft.projectId;
    final project = projectId == null ? null : _database.projects.key(projectId).get();
    _database.items
        .key(id)
        .update(
          (o) => o
            ..title(title)
            ..note(draft.note.trim())
            ..costMinorUnits(draft.cost.minorUnits)
            ..costCurrency(draft.cost.currencyCode)
            ..priority(draft.priority)
            ..project(project)
            ..dueAt(draft.dueAt)
            ..updatedAt(_clock.now()),
        )
        .orThrow();
  }

  void toggleRow(TaskRow row) =>
      _database.items.key(row.id).update((o) => o.isDone(!row.isDone)..updatedAt(_clock.now())).orThrow();

  void trackToggled(TaskRow row) {
    if (row.isDone) {
      log.task.reopened(id: row.id);
      sendTaskChanged(id: row.id, change: TaskChange.reopened);
      return;
    }
    log.task.done(id: row.id);
    analytika.task.completed(openForMinutes: _clock.now().difference(row.createdAt).inMinutes);
    sendTaskChanged(id: row.id, change: TaskChange.completed);
  }

  bool canTrash(TaskId id) => findRow(id)?.isTrashed == false;

  void setTrashed({required TaskId id, required bool isTrashed}) =>
      _database.items.key(id).update((o) => o.isTrashed(isTrashed)..updatedAt(_clock.now())).orThrow();

  Future<JobId> enqueuePurgeTask(TaskId id) => jobs.tasks.purgeTask.add(
    task: PurgeTask(id),
    runAt: _clock.now().add(const Duration(seconds: Configuration.trashUndoSeconds)),
  );

  void trackTrashed() => analytika.task.trashed();

  Future<void> cancelPurge(TaskId id) async {
    final purgeJob = jobs.latest(JobKey('purge:${id.value}')).value;
    if (purgeJob == null) return;
    await jobs.cancel(purgeJob.id);
  }

  void trackRestored() => analytika.task.restored();

  int deleteRow(TaskId id) => _database.items.key(id).delete().orThrow();

  void replaceRows(List<TaskSnapshot> snapshots) {
    _database.items.all.delete().orThrow();
    final projectsByName = <String, ProjectRow>{for (final row in _database.projects.all.get()) row.name: row};
    for (final task in snapshots) {
      _database.items.insert(draftOfSnapshot(task: task, project: projectsByName[task.project])).orThrow();
    }
  }

  TaskRowDraft draftOfSnapshot({required TaskSnapshot task, required ProjectRow? project}) => TaskRowDraft(
    title: task.title,
    note: task.note,
    costMinorUnits: task.cost.minorUnits,
    costCurrency: task.cost.currencyCode,
    priority: task.priority,
    project: project,
    dueAt: task.dueAt,
    isDone: task.isDone,
    createdAt: task.createdAt,
    updatedAt: _clock.now(),
  );

  void logReplaced() => log.task.replaced(count: _tasks.value.length);

  Future<bool> saveIsDoneShown(bool isShown) => _isDoneShown.set(isShown);

  Future<bool> saveSort(TaskSort order) => _sort.set(order);

  Future<bool> saveBudget(Cost cost) => _budget.set(cost);

  Future<bool> saveBudgetAlertRatio(double ratio) => _budgetAlertRatio.set(ratio);

  Future<bool> resetRecentSearches() => _recentSearches.reset();

  Future<void> initializeDatabase() async => _database = await ServicesTables.initialize();

  void logLoaded() => log.task.loaded(count: _tasks.value.length, trashed: _trashed.value.length);
}
