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
import 'task_id.dart';

/// A task of the user, as the database keeps it.
///
/// Two tasks with the same fields are equal, so a list of tasks read
/// again from the database compares equal to the one shown when nothing
/// changed.
final class Task with Parity {
  /// The identifier the database gave this task.
  final TaskId id;

  /// What the user has to do, as typed, never empty.
  final String title;

  /// What the task costs, zero when it costs nothing.
  final Cost cost;

  /// Whether the user marked this task as done.
  final bool isDone;

  /// When this task was added, in UTC.
  final DateTime createdAt;

  /// When this task last changed, in UTC: added, done or open again.
  final DateTime updatedAt;

  /// A task with every field given, built by the task service.
  const Task({
    required this.id,
    required this.title,
    required this.cost,
    required this.isDone,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  void props(ParityProps props) => props
    ..value('id', id)
    ..value('title', title)
    ..value('cost', cost)
    ..value('isDone', isDone)
    ..value('createdAt', createdAt)
    ..value('updatedAt', updatedAt);
}
