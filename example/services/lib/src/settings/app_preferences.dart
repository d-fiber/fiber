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

import '../tasks/cost.dart';

abstract final class AppPreferences {
  static final PreferenceBoolean showDone = PreferenceBoolean(
    key: 'show_done',
    defaultValue: true,
  );
  static final PreferenceBoolean syncOnMeteredNetwork = PreferenceBoolean(
    key: 'sync_on_metered_network',
  );
  static final PreferenceDateTimeOrNull lastSyncedAt = PreferenceDateTimeOrNull(
    key: 'last_synced_at',
  );
  static final PreferenceObject<Cost> budget = PreferenceObject(
    key: 'budget',
    defaultValue: const Cost(minorUnits: 5000, currencyCode: 'EUR'),
    toJson: _costToJson,
    fromJson: _costFromJson,
  );
  static const String _minorUnitsKey = 'minor_units';
  static const String _currencyKey = 'currency';

  static Object? _costToJson(Cost cost) => <String, Object>{
    _minorUnitsKey: cost.minorUnits,
    _currencyKey: cost.currencyCode,
  };

  static Cost _costFromJson(Object json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('A budget is a JSON object.');
    }
    final minorUnits = json[_minorUnitsKey];
    final code = json[_currencyKey];
    if (minorUnits is! int || code is! String) {
      throw FormatException('No budget in $json.');
    }
    return Cost(minorUnits: minorUnits, currencyCode: code);
  }
}
