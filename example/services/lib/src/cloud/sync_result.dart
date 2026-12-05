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

import 'sync_skip_reason.dart';

/// What a call to `SyncService.sync` did: the tasks were sent, or the
/// sync waited for a better network. Two results of the same case with the
/// same fields are equal.
///
/// The set of cases is closed, so a screen switches over it with no
/// default:
///
/// ```dart
/// final message = switch (await Services.cloud.sync.sync()) {
///   SyncDone(:final sentTasks) => '$sentTasks tasks sent.',
///   SyncSkipped(:final reason) => 'Waiting: ${reason.name}.',
/// };
/// ```
sealed class SyncResult with Parity {
  const SyncResult();
}

/// The tasks changed since the last sync were sent.
final class SyncDone extends SyncResult {
  /// How many tasks were sent, zero when none changed since the last sync.
  final int sentTasks;

  /// When the sync completed, in UTC.
  final DateTime completedAt;

  /// A sync that sent [sentTasks] tasks and completed at [completedAt].
  const SyncDone({required this.sentTasks, required this.completedAt});

  @override
  void props(ParityProps props) => props
    ..value('sentTasks', sentTasks)
    ..value('completedAt', completedAt);
}

/// Nothing was sent, because of the network.
final class SyncSkipped extends SyncResult {
  /// Why the sync did not run.
  final SyncSkipReason reason;

  /// A sync that did not run because of [reason].
  const SyncSkipped(this.reason);

  @override
  void props(ParityProps props) => props.value('reason', reason);
}
