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
import 'package:services/services.dart';

import '../../../../gen/app/routes.g.dart';
import '../../../common/extensions/cost_money.dart';

part '../../../../gen/log/tasks/tasks/tasks_provider.g.dart';

@Log(tag: 'task_list')
abstract final class TaskListLogs {
  @InfoLog('Done tasks shown.')
  void doneShown();

  @InfoLog('Done tasks hidden.')
  void doneHidden();

  @InfoLog('Search for {length} characters found {found} tasks.')
  void searched({required int length, required int found});

  @InfoLog('Task taken back from the trash.')
  void undone();
}

enum TasksAction {
  openSettings(AnalytikaId('open_settings')),
  addTask(AnalytikaId('add_task')),
  editTask(AnalytikaId('edit_task')),
  undoTrash(AnalytikaId('undo_trash')),
  clearSearch(AnalytikaId('clear_search')),
  clearRecentSearches(AnalytikaId('clear_recent_searches'));

  final AnalytikaId analytikaId;

  const TasksAction(this.analytikaId);
}

final class TasksState {
  List<Task> _tasks;
  List<Task> _trashed;
  List<Project> projects;
  List<String> recentSearches;
  TaskSort sort;
  bool isDoneShown;
  Money openTotal;
  Money budget;
  bool isOverBudget;
  int completedThisWeek;
  ProjectId? projectFilter;
  List<TaskId>? _foundIds;
  String query = '';

  TasksState({
    required this._tasks,
    required this._trashed,
    required this.projects,
    required this.recentSearches,
    required this.sort,
    required this.isDoneShown,
    required this.openTotal,
    required this.budget,
    required this.isOverBudget,
    required this.completedThisWeek,
  });
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  final _tasks = Services.tasks.task;
  final TextEditingController searchController = TextEditingController();

  TasksProvider()
    : super(
        TasksState(
          tasks: Services.tasks.task.tasks.value,
          trashed: Services.tasks.task.trashed.value,
          projects: Services.tasks.task.projects.value,
          recentSearches: Services.tasks.task.recentSearches.value,
          sort: Services.tasks.task.sort.value,
          isDoneShown: Services.tasks.task.isDoneShown.value,
          openTotal: Services.tasks.task.openTotal.value.toMoney(),
          budget: Services.tasks.task.budget.value.toMoney(),
          isOverBudget: Services.tasks.task.isOverBudget.value,
          completedThisWeek: Services.tasks.task.completedThisWeek.value,
        ),
      ) {
    _tasks.tasks.stream.listen(_onTasks).store(this);
    _tasks.trashed.stream.listen(_onTrashed).store(this);
    _tasks.projects.stream.listen(_onProjects).store(this);
    _tasks.recentSearches.stream.listen(_onRecentSearches).store(this);
    _tasks.sort.stream.listen(_onSort).store(this);
    _tasks.isDoneShown.stream.listen(_onDoneShown).store(this);
    _tasks.openTotal.stream.listen(_onOpenTotal).store(this);
    _tasks.budget.stream.listen(_onBudget).store(this);
    _tasks.isOverBudget.stream.listen(_onOverBudget).store(this);
    _tasks.completedThisWeek.stream.listen(_onCompletedThisWeek).store(this);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> showAddTask(BuildContext context) => context.navigator.tasks.taskForm();

  Future<void> editTask({required BuildContext context, required Task task}) =>
      context.navigator.tasks.taskForm(task.id);

  Future<void> openSettings(BuildContext context) => context.navigator.settings.settings();

  void toggle(Task task) => _tasks.toggle(task.id);

  Future<void> remove(Task task) => _tasks.trash(task.id);

  Future<void> undo() async {
    final task = state.lastTrashed;
    if (task == null) return;
    log.taskList.undone();
    await _tasks.restore(task.id);
  }

  Future<void> setSort(TaskSort order) => _tasks.setSort(order);

  void filterProject(ProjectId? id) {
    if (id == state.projectFilter) return;
    state.projectFilter = id;
    notifyListeners();
  }

  void search(String text) {
    final query = text.trim();
    if (query.isEmpty) {
      clearSearch();
      return;
    }
    final found = _tasks.search(query);
    log.taskList.searched(length: query.length, found: found.length);
    state
      ..query = query
      .._foundIds = found.map((task) => task.id).toList();
    notifyListeners();
  }

  void searchRecent(String text) {
    searchController.text = text;
    search(text);
  }

  void clearSearch() {
    searchController.clear();
    if (state._foundIds == null) return;
    state
      ..query = ''
      .._foundIds = null;
    notifyListeners();
  }

  Future<void> clearRecentSearches() => _tasks.clearRecentSearches();

  Future<void> setDoneShown(bool isShown) async {
    if (isShown) {
      log.taskList.doneShown();
    } else {
      log.taskList.doneHidden();
    }
    await _tasks.setDoneShown(isShown);
  }

  void _onTasks(List<Task> tasks) {
    if (listEquals(tasks, state._tasks)) return;
    state._tasks = tasks;
    notifyListeners();
  }

  void _onTrashed(List<Task> trashed) {
    if (listEquals(trashed, state._trashed)) return;
    state._trashed = trashed;
    notifyListeners();
  }

  void _onProjects(List<Project> projects) {
    if (listEquals(projects, state.projects)) return;
    state.projects = projects;
    notifyListeners();
  }

  void _onRecentSearches(List<String> searches) {
    if (listEquals(searches, state.recentSearches)) return;
    state.recentSearches = searches;
    notifyListeners();
  }

  void _onSort(TaskSort sort) {
    if (sort == state.sort) return;
    state.sort = sort;
    notifyListeners();
  }

  void _onDoneShown(bool isDoneShown) {
    if (isDoneShown == state.isDoneShown) return;
    state.isDoneShown = isDoneShown;
    notifyListeners();
  }

  void _onOpenTotal(Cost openTotal) {
    final money = openTotal.toMoney();
    if (money == state.openTotal) return;
    state.openTotal = money;
    notifyListeners();
  }

  void _onBudget(Cost budget) {
    final money = budget.toMoney();
    if (money == state.budget) return;
    state.budget = money;
    notifyListeners();
  }

  void _onOverBudget(bool isOverBudget) {
    if (isOverBudget == state.isOverBudget) return;
    state.isOverBudget = isOverBudget;
    notifyListeners();
  }

  void _onCompletedThisWeek(int count) {
    if (count == state.completedThisWeek) return;
    state.completedThisWeek = count;
    notifyListeners();
  }
}

extension TasksStateExtension on TasksState {
  bool get isSearching => _foundIds != null;

  List<Task> get visibleTasks {
    final filter = projectFilter;
    final ids = _foundIds;
    final listed = ids == null ? _tasks : <Task>[for (final id in ids) ..._tasks.where((task) => task.id == id)];
    if (filter == null) return listed;
    return <Task>[
      for (final task in listed)
        if (task.projectId == filter) task,
    ];
  }

  Task? get lastTrashed {
    Task? last;
    for (final task in _trashed) {
      if (last == null || task.updatedAt.isAfter(last.updatedAt)) last = task;
    }
    return last;
  }
}
