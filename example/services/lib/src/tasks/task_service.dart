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

import 'cost.dart';
import 'task.dart';
import 'task_id.dart';
import 'task_title_empty_error.dart';

/// The tasks of the user, kept in the encrypted database of the app, with
/// the budget they are compared with.
///
/// A screen reads it as `Services.tasks.task`:
///
/// ```dart
/// final task = await Services.tasks.task.add(
///   title: 'Buy bread',
///   cost: const Cost(minorUnits: 250, currencyCode: 'EUR'),
/// );
/// await Services.tasks.task.toggle(task.id);
/// ```
abstract interface class TaskService {
  /// Every task, the oldest first, read now and followed after.
  Observable<List<Task>> get tasks;

  /// Whether the list shows the tasks already done.
  Observable<bool> get showDone;

  /// The budget the open tasks are compared with.
  Observable<Cost> get budget;

  /// What the open tasks in the currency of [budget] cost together.
  Cost get openTotal;

  /// The tasks that changed after [since], every task when [since] is
  /// `null`.
  List<Task> changedSince(DateTime? since);

  /// Adds an open task named [title] that costs [cost], and returns it.
  ///
  /// Throws a [TaskTitleEmptyError] when [title] holds only spaces.
  Future<Task> add({required String title, required Cost cost});

  /// Marks the task [id] as done when it is open, and open again when it
  /// is done. Does nothing for a task that no longer exists.
  Future<void> toggle(TaskId id);

  /// Removes the task [id]. Does nothing for a task that no longer exists.
  Future<void> remove(TaskId id);

  /// Shows the tasks already done when [isShown] is `true`, and hides them
  /// otherwise.
  Future<void> setShowDone(bool isShown);
}
