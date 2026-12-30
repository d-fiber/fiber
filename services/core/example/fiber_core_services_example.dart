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

/// A service and the scope that starts it, as the generated `Services` of
/// fiber_app_services or fiber_backend_services writes it.
///
/// ```sh
/// dart run example/fiber_core_services_example.dart
/// ```
library;

import 'dart:async';
import 'dart:io';

import 'package:fiber_core_services/fiber_core_services.dart';
import 'package:fiber_core_services/generated.dart';

/// What the rest of the program reads.
abstract interface class RateService {
  /// The rate of [currency] against the euro.
  double rateOf(String currency);
}

/// The service: it loads its rates once, before anything reads it, and
/// stops its refresh when the services stop.
@Service()
final class RateServiceImpl extends ServiceImpl implements RateService {
  final Map<String, double> _rates = {};
  Timer? _refresh;

  /// A service that loads its rates on [initialize].
  RateServiceImpl();

  @override
  Future<void> initialize() async {
    _load();
    _refresh = Timer.periodic(const Duration(hours: 1), (_) => _load());
  }

  @override
  double rateOf(String currency) => _rates[currency] ?? 1;

  @override
  void dispose() => _refresh?.cancel();

  void _load() => _rates['USD'] = 1.08;
}

final ServiceScope _scope = ServiceScope();
final ServiceSlot<RateService> _rates = _scope.slot();

/// Starts the services, reads one, then stops them.
Future<void> main() async {
  await _scope.initialize(() async {
    final rates = RateServiceImpl();
    await _rates.start(service: rates, implementation: rates);
  });
  stdout.writeln('1 EUR = ${_rates.service.rateOf('USD')} USD');
  await _scope.dispose();
}
