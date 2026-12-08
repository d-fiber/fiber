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

import '../../../../gen/app_routes.g.dart';
import '../../../../gen/strings.g.dart';
import '../../../common/extensions/cost_money.dart';

part '../../../../gen/log/src/features/tasks/add_task/add_task_provider.g.dart';

enum AddTaskError { emptyTitle, invalidCost }

@LogMessages(tag: 'add_task')
abstract final class AddTaskLogs {
  @InfoLog('Task form saved.')
  void saved();

  @WarningLog('Task form refused.')
  void formRefused({required AddTaskError reason});
}

final class AddTaskState {
  String _title = '';
  String _cost = '';
  AddTaskError? _error;
}

final class AddTaskProvider extends ProviderNotifier<AddTaskState> {
  final _tasks = Services.tasks.task;

  AddTaskProvider() : super(AddTaskState());

  Currency get currency => _tasks.budget.value.toMoney().currency;

  void setTitle(String title) {
    state._title = title;
    _clearError(AddTaskError.emptyTitle);
  }

  void setCost(String cost) {
    state._cost = cost;
    _clearError(AddTaskError.invalidCost);
  }

  Future<void> save(BuildContext context) async {
    if (state._title.trim().isEmpty) {
      _refuse(AddTaskError.emptyTitle);
      return;
    }
    final cost = _parseCost();
    if (cost == null) {
      _refuse(AddTaskError.invalidCost);
      return;
    }
    await _tasks.add(title: state._title, cost: cost.toCost());
    log.addTask.saved();
    if (context.mounted) {
      context.navigator.pop();
    }
  }

  Money? _parseCost() {
    final text = state._cost.trim().replaceAll(',', '.');
    if (text.isEmpty) return Money.zero(currency);
    final cost = Money.tryParse(text: text, currency: currency);
    return cost == null || cost.isNegative ? null : cost;
  }

  void _refuse(AddTaskError error) {
    log.addTask.formRefused(reason: error);
    if (error == state._error) return;
    state._error = error;
    notifyListeners();
  }

  void _clearError(AddTaskError error) {
    if (state._error != error) return;
    state._error = null;
    notifyListeners();
  }
}

extension AddTaskStateExtension on AddTaskState {
  String? get titleError =>
      _error == AddTaskError.emptyTitle ? S.add.emptyTitle : null;

  String? get costError =>
      _error == AddTaskError.invalidCost ? S.add.invalidCost : null;
}
