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
import '../../../../gen/app/strings.g.dart';
import '../../../common/extensions/cost_money.dart';

part '../../../../gen/log/tasks/task_form/task_form_provider.g.dart';

const int _titleMaxLength = 120;

enum TaskFormError { emptyTitle, longTitle, invalidCost }

enum TaskDue {
  none(0),
  today(0),
  tomorrow(1),
  nextWeek(7);

  final int days;

  const TaskDue(this.days);
}

@Log(tag: 'task_form')
abstract final class TaskFormLogs {
  @InfoLog('Task form saved.')
  void saved({required bool isEdit});

  @WarningLog('Task form refused.')
  void formRefused({required TaskFormError reason});
}

final class TaskFormState {
  final TaskId? taskId;
  final String note;
  String _title;
  String _cost;
  TaskPriority priority;
  ProjectId? projectId;
  DateTime? dueAt;
  List<Project> projects;
  TaskFormError? _error;

  TaskFormState({
    required this.taskId,
    required this.note,
    required this._title,
    required this._cost,
    required this.priority,
    required this.projectId,
    required this.dueAt,
    required this.projects,
  });

  factory TaskFormState.of({required Task? task, required List<Project> projects}) {
    final cost = task?.cost.toMoney();
    return TaskFormState(
      taskId: task?.id,
      note: (task?.note).orEmpty,
      title: (task?.title).orEmpty,
      cost: cost == null || cost.isZero ? '' : Format.number.decimal(value: cost.amount, digits: cost.currency.digits),
      priority: task?.priority ?? TaskPriority.normal,
      projectId: task?.projectId,
      dueAt: task?.dueAt,
      projects: projects,
    );
  }
}

final class TaskFormProvider extends ProviderNotifier<TaskFormState> {
  final _tasks = Services.tasks.task;
  late final TextEditingController titleController = TextEditingController(text: state._title);
  late final TextEditingController costController = TextEditingController(text: state._cost);
  late final TextEditingController noteController = TextEditingController(text: state.note);

  TaskFormProvider({TaskId? taskId})
    : super(
        TaskFormState.of(
          task: taskId == null ? null : Services.tasks.task.taskOf(taskId),
          projects: Services.tasks.task.projects.value,
        ),
      ) {
    _tasks.projects.stream.listen(_onProjects).store(this);
  }

  @override
  void dispose() {
    titleController.dispose();
    costController.dispose();
    noteController.dispose();
    super.dispose();
  }

  bool get isEdit => state.taskId != null;

  Currency get currency => _tasks.budget.value.toMoney().currency;

  void setTitle(String title) {
    state._title = title;
    _clearError(TaskFormError.emptyTitle);
    _clearError(TaskFormError.longTitle);
  }

  void setCost(String cost) {
    state._cost = cost;
    _clearError(TaskFormError.invalidCost);
  }

  void setPriority(TaskPriority priority) {
    if (priority == state.priority) return;
    state.priority = priority;
    notifyListeners();
  }

  void setProject(ProjectId? id) {
    if (id == state.projectId) return;
    state.projectId = id;
    notifyListeners();
  }

  void setDue(TaskDue due) {
    final now = DateTime.now();
    final dueAt = due == TaskDue.none ? null : DateTime(now.year, now.month, now.day + due.days).toUtc();
    if (dueAt == state.dueAt) return;
    state.dueAt = dueAt;
    notifyListeners();
  }

  Future<void> save(BuildContext context) async {
    if (submit() && context.mounted) {
      context.navigator.pop();
    }
  }

  bool submit() {
    final title = state._title.trim();
    if (title.isEmpty) return _refuse(TaskFormError.emptyTitle);
    if (title.length > _titleMaxLength) return _refuse(TaskFormError.longTitle);
    final cost = _parseCost();
    if (cost == null) return _refuse(TaskFormError.invalidCost);
    final draft = TaskDraft(
      title: title,
      cost: cost.toCost(),
      note: noteController.text,
      priority: state.priority,
      projectId: state.projectId,
      dueAt: state.dueAt,
    );
    final id = state.taskId;
    if (id == null) {
      _tasks.add(draft);
    } else {
      _tasks.edit(id: id, draft: draft);
    }
    log.taskForm.saved(isEdit: id != null);
    return true;
  }

  Money? _parseCost() {
    final text = state._cost.replaceAll(RegExp(r'\s'), '');
    if (text.isEmpty) return Money.zero(currency);
    final separator = text.lastIndexOf(RegExp('[.,]'));
    final normalized = separator < 0
        ? text
        : '${text.substring(0, separator).replaceAll(RegExp('[.,]'), '')}.${text.substring(separator + 1)}';
    final cost = Money.tryParse(text: normalized, currency: currency);
    return cost == null || cost.isNegative ? null : cost;
  }

  bool _refuse(TaskFormError error) {
    log.taskForm.formRefused(reason: error);
    if (error != state._error) {
      state._error = error;
      notifyListeners();
    }
    return false;
  }

  void _clearError(TaskFormError error) {
    if (state._error != error) return;
    state._error = null;
    notifyListeners();
  }

  void _onProjects(List<Project> projects) {
    if (listEquals(projects, state.projects)) return;
    state.projects = projects;
    notifyListeners();
  }
}

extension TaskFormStateExtension on TaskFormState {
  String get screenTitle => taskId == null ? S.taskForm.title : S.taskForm.editTitle;

  String? get titleError => switch (_error) {
    TaskFormError.emptyTitle => S.taskForm.emptyTitle,
    TaskFormError.longTitle => S.taskForm.longTitle,
    TaskFormError.invalidCost || null => null,
  };

  String? get costError => _error == TaskFormError.invalidCost ? S.taskForm.invalidCost : null;

  TaskDue? get due {
    final at = dueAt?.toLocal();
    if (at == null) return TaskDue.none;
    final now = DateTime.now();
    final day = DateTime(at.year, at.month, at.day);
    return TaskDue.values.skip(1).where((due) => day == DateTime(now.year, now.month, now.day + due.days)).firstOrNull;
  }

  String? get dueText {
    final at = dueAt;
    return at == null ? null : Format.date.long(at.toLocal());
  }
}
