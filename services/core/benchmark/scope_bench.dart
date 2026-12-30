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

/// The time a scope takes to start and dispose of its services, in
/// microseconds per round of [services] services.
///
/// It times two kinds of services, each [rounds] times after a warm-up of
/// a tenth of it, three rounds of each:
///
/// - `plain`, with no `initialize()` nor `dispose()` of their own, which the
///   generated code puts in their slot with `fill`;
/// - `hooked`, which override both, started with `start`.
///
/// It runs compiled, as a server does:
///
/// ```sh
/// dart build cli -t benchmark/scope_bench.dart
/// build/cli/macos_arm64/bundle/bin/scope_bench
/// ```
library;

import 'dart:io';

import 'package:fiber_core_services/fiber_core_services.dart';
import 'package:fiber_core_services/generated.dart';

/// How many services of each kind the scope holds.
const int services = 50;

/// How many times a start and a dispose are timed.
const int rounds = 20000;

/// Times the start and the dispose of each kind of service, and prints
/// what a round costs.
Future<void> main() async {
  final scope = ServiceScope();
  final plain = [for (var index = 0; index < services; index++) scope.slot<PlainService>()];
  final hooked = [for (var index = 0; index < services; index++) scope.slot<HookedService>()];
  await measure(
    kind: 'plain',
    scope: scope,
    create: () async {
      for (final slot in plain) {
        final service = PlainService();
        slot.fill(service: service, implementation: service);
      }
    },
  );
  await measure(
    kind: 'hooked',
    scope: scope,
    create: () async {
      for (final slot in hooked) {
        final service = HookedService();
        await slot.start(service: service, implementation: service);
      }
    },
  );
}

/// Prints the microseconds a start and a dispose of [scope] take with
/// [create], three times, after a warm-up.
Future<void> measure({required String kind, required ServiceScope scope, required CreateServices create}) async {
  for (var index = 0; index < rounds ~/ 10; index++) {
    await scope.initialize(create);
    await scope.dispose();
  }
  for (var round = 0; round < 3; round++) {
    final stopwatch = Stopwatch()..start();
    for (var index = 0; index < rounds; index++) {
      await scope.initialize(create);
      await scope.dispose();
    }
    stopwatch.stop();
    final cost = (stopwatch.elapsedMicroseconds / rounds).toStringAsFixed(2);
    stdout.writeln('$kind round $round: $cost us per initialize+dispose of $services services');
  }
}

/// A service with no `initialize()` nor `dispose()` of its own, one object
/// each, as a service with state of its own is.
final class PlainService extends ServiceImpl {
  /// A plain service.
  PlainService();
}

/// A service that overrides `initialize()` and `dispose()`.
final class HookedService extends ServiceImpl {
  /// How many times it was initialized and not disposed of yet.
  int ticks = 0;

  /// A hooked service.
  HookedService();

  @override
  Future<void> initialize() async => ticks++;

  @override
  void dispose() => ticks--;
}
