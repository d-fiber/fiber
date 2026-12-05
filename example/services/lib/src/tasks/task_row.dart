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

import 'task_id.dart';

/// A task as its row in the database keeps it: the cost split into its
/// amount and the code of its currency, since a column holds one value.
///
/// `@Table` gives it a typed table, `ServicesTables.items`, read and written
/// without SQL. The service turns each row into the `Task` the app sees.
@Table(name: 'items')
final class TaskRow {
  /// The key the database gave the task, never reused.
  final TaskId id;

  /// What the user has to do, as typed, never empty.
  final String title;

  /// The amount of the cost, in the minor units of its currency.
  final int costMinorUnits;

  /// The ISO 4217 code of the currency of the cost.
  final String costCurrency;

  /// Whether the user marked the task as done.
  final bool isDone;

  /// When the task was added, in UTC.
  final DateTime createdAt;

  /// When the task last changed, in UTC, indexed for the sync that reads
  /// the tasks changed since a time.
  @Indexed()
  final DateTime updatedAt;

  /// A row with every column given, read back by the table.
  const TaskRow({
    required this.id,
    required this.title,
    required this.costMinorUnits,
    required this.costCurrency,
    required this.createdAt,
    required this.updatedAt,
    this.isDone = false,
  });
}
