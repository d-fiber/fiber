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

final class FakeSyncService implements SyncService {
  SyncResult nextResult;
  int syncs = 0;
  final ObservableObjectOrNull<DateTime> _lastSyncedAt = ObservableObjectOrNull<DateTime>();
  final ObservableBoolean _isSyncing = ObservableBoolean();
  final ObservableBoolean _isMeteredSyncAllowed = ObservableBoolean();

  FakeSyncService(this.nextResult);

  @override
  Observable<DateTime?> get lastSyncedAt => _lastSyncedAt.observable();

  @override
  Observable<bool> get isSyncing => _isSyncing.observable();

  @override
  Observable<int> get pendingChanges => const Observable<int>.constant(0);

  @override
  Observable<bool> get isMeteredSyncAllowed => _isMeteredSyncAllowed.observable();

  @override
  Future<SyncResult> sync() async {
    syncs++;
    final result = nextResult;
    if (result is SyncDone) {
      _lastSyncedAt.value = result.completedAt;
    }
    return result;
  }

  @override
  Future<void> setMeteredSyncAllowed(bool isAllowed) async => _isMeteredSyncAllowed.value = isAllowed;
}
