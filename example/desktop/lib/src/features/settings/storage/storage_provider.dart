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

import '../../../../gen/app/strings.g.dart';

part '../../../../gen/log/settings/storage/storage_provider.g.dart';

const int _megabyte = 1024 * 1024;

enum StorageAction {
  clearKind(AnalytikaId('clear_media_kind')),
  trim(AnalytikaId('trim_media'));

  final AnalytikaId analytikaId;

  const StorageAction(this.analytikaId);
}

enum StorageBudget {
  small(50 * _megabyte),
  medium(100 * _megabyte),
  large(250 * _megabyte),
  huge(500 * _megabyte);

  final int bytes;

  const StorageBudget(this.bytes);
}

enum StorageMaxAge {
  week(Duration(days: 7)),
  month(Duration(days: 30)),
  quarter(Duration(days: 90));

  final Duration age;

  const StorageMaxAge(this.age);
}

@Log(tag: 'storage_settings')
abstract final class StorageSettingsLogs {
  @InfoLog('Media of one kind cleared from the settings.')
  void cleared({required MediaKind kind});

  @InfoLog('Media trimmed from the settings.')
  void trimmed();
}

final class StorageState {
  List<MediaUsage> usage;
  int budgetBytes;
  Duration maxAge;

  StorageState({required this.usage, required this.budgetBytes, required this.maxAge});
}

final class StorageProvider extends ProviderNotifier<StorageState> {
  final _storage = Services.storage.storage;

  StorageProvider()
    : super(
        StorageState(
          usage: Services.storage.storage.usage.value,
          budgetBytes: Services.storage.storage.mediaBudgetBytes.value,
          maxAge: Services.storage.storage.mediaMaxAge.value,
        ),
      ) {
    _storage.usage.stream.listen(_onUsage).store(this);
    _storage.mediaBudgetBytes.stream.listen(_onBudget).store(this);
    _storage.mediaMaxAge.stream.listen(_onMaxAge).store(this);
  }

  Future<void> clear(MediaKind kind) async {
    log.storageSettings.cleared(kind: kind);
    await _storage.clear(kind);
  }

  Future<void> trim() async {
    log.storageSettings.trimmed();
    await _storage.trim();
  }

  Future<void> setBudget(StorageBudget budget) => _storage.setMediaBudgetBytes(budget.bytes);

  Future<void> setMaxAge(StorageMaxAge maxAge) => _storage.setMediaMaxAge(maxAge.age);

  void _onUsage(List<MediaUsage> usage) {
    if (listEquals(usage, state.usage)) return;
    state.usage = usage;
    notifyListeners();
  }

  void _onBudget(int bytes) {
    if (bytes == state.budgetBytes) return;
    state.budgetBytes = bytes;
    notifyListeners();
  }

  void _onMaxAge(Duration age) {
    if (age == state.maxAge) return;
    state.maxAge = age;
    notifyListeners();
  }
}

extension StorageStateExtension on StorageState {
  int get totalBytes => usage.fold(0, (total, kind) => total + kind.bytes);

  String get totalText => '${S.storage.used}: ${Format.unit.fileSize(size: DataSize.bytes(totalBytes))}';

  StorageBudget? get budget => StorageBudget.values.where((budget) => budget.bytes == budgetBytes).firstOrNull;

  StorageMaxAge? get maxAgeChoice => StorageMaxAge.values.where((choice) => choice.age == maxAge).firstOrNull;
}
