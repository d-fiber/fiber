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

import '../../../gen/strings.g.dart';

part '../../../gen/log/src/features/settings/settings_provider.g.dart';

@LogMessages(tag: 'settings')
abstract final class SettingsLogs {
  @InfoLog('Sync asked from the settings.')
  void syncAsked({required int sent});

  @InfoLog('Sync skipped.')
  void syncSkipped({required SyncSkipReason reason});
}

final class SettingsState {
  DateTime? _lastSyncedAt;
  bool _isSyncing;
  bool syncOnMeteredNetwork;
  bool isAnalyticsShared;
  SyncResult? lastResult;

  SettingsState({
    required this._lastSyncedAt,
    required this._isSyncing,
    required this.syncOnMeteredNetwork,
    required this.isAnalyticsShared,
  });
}

final class SettingsProvider extends ProviderNotifier<SettingsState> {
  final _sync = Services.cloud.sync;
  final _consent = Services.privacy.consent;

  SettingsProvider()
    : super(
        SettingsState(
          lastSyncedAt: Services.cloud.sync.lastSyncedAt.value,
          isSyncing: Services.cloud.sync.isSyncing.value,
          syncOnMeteredNetwork: Services.cloud.sync.syncOnMeteredNetwork.value,
          isAnalyticsShared: Services.privacy.consent.isAnalyticsShared.value,
        ),
      ) {
    _sync.lastSyncedAt.stream.listen(_onLastSyncedAt).store(this);
    _sync.isSyncing.stream.listen(_onSyncing).store(this);
    _sync.syncOnMeteredNetwork.stream.listen(_onSyncOnMetered).store(this);
    _consent.isAnalyticsShared.stream.listen(_onAnalyticsShared).store(this);
  }

  Future<void> Function()? get onSyncNow => state._isSyncing ? null : _syncNow;

  Future<void> setSyncOnMeteredNetwork(bool isAllowed) =>
      _sync.setSyncOnMeteredNetwork(isAllowed);

  void setAnalyticsShared(bool isShared) =>
      _consent.setAnalyticsShared(isShared);

  Future<void> _syncNow() async {
    final result = await _sync.sync();
    if (disposed) return;
    switch (result) {
      case SyncDone(:final sentTasks):
        log.settings.syncAsked(sent: sentTasks);
      case SyncSkipped(:final reason):
        log.settings.syncSkipped(reason: reason);
    }
    state.lastResult = result;
    notifyListeners();
  }

  void _onLastSyncedAt(DateTime? lastSyncedAt) {
    if (lastSyncedAt == state._lastSyncedAt) return;
    state._lastSyncedAt = lastSyncedAt;
    notifyListeners();
  }

  void _onSyncing(bool isSyncing) {
    if (isSyncing == state._isSyncing) return;
    state._isSyncing = isSyncing;
    notifyListeners();
  }

  void _onSyncOnMetered(bool isAllowed) {
    if (isAllowed == state.syncOnMeteredNetwork) return;
    state.syncOnMeteredNetwork = isAllowed;
    notifyListeners();
  }

  void _onAnalyticsShared(bool isShared) {
    if (isShared == state.isAnalyticsShared) return;
    state.isAnalyticsShared = isShared;
    notifyListeners();
  }
}

extension SettingsStateExtension on SettingsState {
  String get lastSyncedText {
    final at = _lastSyncedAt;
    return at == null
        ? S.settings.neverSynced
        : '${S.settings.lastSynced}: ${Format.date.dateTime(at.toLocal())}';
  }
}
