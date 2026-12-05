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

/// The preferences of the app, loaded by `FiberServices.initialize()`
/// before the `init()` of the first service.
///
/// They stay inside the services package: the app reads and changes them
/// through the services, never directly.
// The preferences are declared once and read from anywhere, so the members
// are static.
// ignore: avoid_classes_with_only_static_members
abstract final class AppPreferences {
  /// Whether the list shows the tasks already done, `true` by default.
  static final PreferenceBoolean showDone = PreferenceBoolean(
    key: 'show_done',
    defaultValue: true,
  );

  /// Whether a sync may run on a network billed by the amount used,
  /// `false` by default.
  static final PreferenceBoolean syncOnMeteredNetwork = PreferenceBoolean(
    key: 'sync_on_metered_network',
  );

  /// When the last sync completed, in UTC, `null` before the first one.
  static final PreferenceDateTimeOrNull lastSyncedAt = PreferenceDateTimeOrNull(
    key: 'last_synced_at',
  );

  /// The budget the open tasks are compared with, 50 euros by default.
  ///
  /// It is kept as JSON with its minor units and its currency code, so a
  /// budget in another currency keeps its own decimals.
  static final PreferenceObject<Money> budget = PreferenceObject(
    key: 'budget',
    defaultValue: const Money.minor(minorUnits: 5000, currency: Currency.eur),
    toJson: _moneyToJson,
    fromJson: _moneyFromJson,
  );
  static const String _minorUnitsKey = 'minor_units';
  static const String _currencyKey = 'currency';

  static Object? _moneyToJson(Money money) => <String, Object>{
    _minorUnitsKey: money.minorUnits,
    _currencyKey: money.currency.code,
  };

  static Money _moneyFromJson(Object json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('A budget is a JSON object.');
    }
    final minorUnits = json[_minorUnitsKey];
    final code = json[_currencyKey];
    final currency = code is String ? Currency.ofCode(code) : null;
    if (minorUnits is! int || currency == null) {
      throw FormatException('No budget in $json.');
    }
    return Money.minor(minorUnits: minorUnits, currency: currency);
  }
}
