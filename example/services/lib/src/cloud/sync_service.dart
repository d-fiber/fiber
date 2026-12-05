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

import 'sync_result.dart';

/// Sends the tasks changed since the last sync, when the network allows
/// it.
///
/// A screen reads it as `Services.cloud.sync`:
///
/// ```dart
/// final result = await Services.cloud.sync.sync();
/// ```
abstract interface class SyncService {
  /// When the last sync completed, in UTC, `null` before the first one.
  Observable<DateTime?> get lastSyncedAt;

  /// Whether a sync is running now.
  Observable<bool> get isSyncing;

  /// Whether a sync may run on a network billed by the amount used.
  Observable<bool> get syncOnMeteredNetwork;

  /// Sends the tasks changed since [lastSyncedAt], once the network of the
  /// device answers and, when it is metered, only if
  /// [syncOnMeteredNetwork] allows it.
  ///
  /// A second call while a sync runs returns a [SyncSkipped] at once
  /// rather than sending the same tasks twice.
  Future<SyncResult> sync();

  /// Allows a sync on a metered network when [isAllowed] is `true`.
  Future<void> setSyncOnMeteredNetwork(bool isAllowed);
}
