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

/// An amount of money as the services keep it: whole minor units of a
/// currency named by its ISO 4217 code, such as 250 and `EUR` for 2.50 €.
///
/// The services hold plain values, since `Money` is a package of the app:
/// the app turns a cost into `Money` to write it on screen, and the amount
/// the user typed back into a cost.
///
/// ```dart
/// const bread = Cost(minorUnits: 250, currencyCode: 'EUR');
/// ```
final class Cost with Parity {
  /// The amount, in the minor units of the currency: cents for the euro.
  final int minorUnits;

  /// The ISO 4217 code of the currency, such as `EUR`.
  final String currencyCode;

  /// An amount of [minorUnits] in the currency [currencyCode].
  const Cost({required this.minorUnits, required this.currencyCode});

  @override
  void props(ParityProps props) => props
    ..value('minorUnits', minorUnits)
    ..value('currencyCode', currencyCode);
}
