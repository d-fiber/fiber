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

enum SettingsEvent {
  sync(AnalytikaId('sync')),
  offline(AnalytikaId('sync_offline')),
  meteredNetwork(AnalytikaId('sync_metered')),
  alreadyRunning(AnalytikaId('sync_running'));

  final AnalytikaId analytikaId;

  const SettingsEvent(this.analytikaId);
}

final class SettingsState {
  DateTime? _lastSyncedAt;
  bool _isSyncing;
  bool syncOnMeteredNetwork;
  AnalytikaConsent _consent;
  SyncResult? lastResult;

  SettingsState({
    required this._lastSyncedAt,
    required this._isSyncing,
    required this.syncOnMeteredNetwork,
    required this._consent,
  });
}

final class SettingsProvider extends ProviderNotifier<SettingsState> {
  final _sync = Services.cloud.sync;

  SettingsProvider()
    : super(
        SettingsState(
          lastSyncedAt: Services.cloud.sync.lastSyncedAt.value,
          isSyncing: Services.cloud.sync.isSyncing.value,
          syncOnMeteredNetwork: Services.cloud.sync.syncOnMeteredNetwork.value,
          consent: Analytika.consent.state.value,
        ),
      ) {
    _sync.lastSyncedAt.stream.listen(_onLastSyncedAt).store(this);
    _sync.isSyncing.stream.listen(_onSyncing).store(this);
    _sync.syncOnMeteredNetwork.stream.listen(_onSyncOnMetered).store(this);
  }

  Future<void> Function()? get onSyncNow => state._isSyncing ? null : _syncNow;

  Future<void> setSyncOnMeteredNetwork(bool isAllowed) =>
      _sync.setSyncOnMeteredNetwork(isAllowed);

  void setAnalytikaShared(bool isShared) {
    final consent = isShared
        ? AnalytikaConsent.granted
        : AnalytikaConsent.denied;
    Analytika.consent.set(consent);
    logan.info(
      message: 'Analytics consent changed.',
      data: {'consent': consent.name},
    );
    state._consent = consent;
    notifyListeners();
  }

  Future<void> _syncNow() async {
    if (state.lastResult is SyncSkipped) {
      analytika.retried(SettingsEvent.sync.analytikaId);
    }
    final result = await _sync.sync();
    if (disposed) return;
    switch (result) {
      case SyncDone(:final sentTasks):
        logan.info(
          message: 'Sync asked from the settings.',
          data: {'sent': sentTasks},
        );
      case SyncSkipped(:final reason):
        logan.info(message: 'Sync skipped.', data: {'reason': reason.name});
        analytika.errorShown(_skippedEvent(reason).analytikaId);
    }
    state.lastResult = result;
    notifyListeners();
  }

  static SettingsEvent _skippedEvent(SyncSkipReason reason) => switch (reason) {
    SyncSkipReason.offline => SettingsEvent.offline,
    SyncSkipReason.meteredNetwork => SettingsEvent.meteredNetwork,
    SyncSkipReason.alreadyRunning => SettingsEvent.alreadyRunning,
  };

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
}

extension SettingsStateExtension on SettingsState {
  String get lastSyncedText {
    final at = _lastSyncedAt;
    return at == null
        ? S.settings.neverSynced
        : '${S.settings.lastSynced}: ${Format.date.dateTime(at.toLocal())}';
  }

  bool get isAnalyticsShared => _consent == AnalytikaConsent.granted;
}
