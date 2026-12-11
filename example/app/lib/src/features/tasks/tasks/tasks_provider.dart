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

import '../../../../gen/app/routes.g.dart';
import '../../../common/extensions/cost_money.dart';

part '../../../../gen/log/tasks/tasks/tasks_provider.g.dart';

@LogMessages(tag: 'task_list')
abstract final class TaskListLogs {
  @InfoLog('Done tasks shown.')
  void doneShown();

  @InfoLog('Done tasks hidden.')
  void doneHidden();
}

enum TasksAction {
  openSettings(AnalytikaId('open_settings')),
  addTask(AnalytikaId('add_task'));

  final AnalytikaId analytikaId;

  const TasksAction(this.analytikaId);
}

final class TasksState {
  List<Task> _tasks;
  bool isDoneShown;
  Money openTotal;
  Money budget;

  TasksState({required this._tasks, required this.isDoneShown, required this.openTotal, required this.budget});
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  final _tasks = Services.tasks.task;

  TasksProvider()
    : super(
        TasksState(
          tasks: Services.tasks.task.tasks.value,
          isDoneShown: Services.tasks.task.isDoneShown.value,
          openTotal: Services.tasks.task.openTotal.toMoney(),
          budget: Services.tasks.task.budget.value.toMoney(),
        ),
      ) {
    _tasks.tasks.stream.listen(_onTasks).store(this);
    _tasks.isDoneShown.stream.listen(_onDoneShown).store(this);
    _tasks.budget.stream.listen(_onBudget).store(this);
  }

  Future<void> openAddTask(BuildContext context) => context.navigator.tasks.addTask();

  Future<void> openSettings(BuildContext context) => context.navigator.settings();

  Future<void> toggle(Task task) => _tasks.toggle(task.id);

  Future<void> remove(Task task) => _tasks.remove(task.id);

  Future<void> setDoneShown({required bool isShown}) async {
    if (isShown) {
      log.taskList.doneShown();
    } else {
      log.taskList.doneHidden();
    }
    await _tasks.setDoneShown(isShown: isShown);
  }

  void _onTasks(List<Task> tasks) {
    if (listEquals(tasks, state._tasks)) return;
    state
      .._tasks = tasks
      ..openTotal = _tasks.openTotal.toMoney();
    notifyListeners();
  }

  void _onDoneShown(bool isDoneShown) {
    if (isDoneShown == state.isDoneShown) return;
    state.isDoneShown = isDoneShown;
    notifyListeners();
  }

  void _onBudget(Cost budget) {
    final money = budget.toMoney();
    if (money == state.budget) return;
    state
      ..budget = money
      ..openTotal = _tasks.openTotal.toMoney();
    notifyListeners();
  }
}

extension TasksStateExtension on TasksState {
  List<Task> get visibleTasks => isDoneShown
      ? _tasks
      : <Task>[
          for (final task in _tasks)
            if (!task.isDone) task,
        ];

  bool get isOverBudget => openTotal > budget;
}
