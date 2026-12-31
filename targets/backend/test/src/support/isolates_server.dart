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

import 'dart:isolate';
import 'dart:math';

import 'package:fiber_backend/server.dart';

import 'fake_server_services.dart';

/// A number drawn once per isolate, which tells the isolates apart.
final _isolate = Random.secure().nextInt(1 << 32);

/// Answers the number of its isolate.
final class _Isolate extends Get<void> {
  @override
  Future<Result<int>> call(RequestContext<void> context) async => Ok(value: _isolate);
}

/// Answers the number of its isolate after a second in the first isolate
/// and two in the others, so that a stop finds requests in flight.
final class _Slow extends Get<void> {
  @override
  Future<Result<int>> call(RequestContext<void> context) async {
    final isFirst = Isolate.current.debugName == 'main';
    await Future<void>.delayed(Duration(seconds: isFirst ? 1 : 2));
    return Ok(value: _isolate);
  }
}

/// A server of several isolates whose services open only Valkey and the
/// database, which its readiness probe follows.
final class _App extends ScribeServer {
  const _App();

  @override
  ServerServices get services => const FakeServerServices(isOpeningStores: true);

  @override
  List<ScribeRoute> scribeRoutes() => [
    ScribeRoute(pattern: '/isolate', endpoints: Endpoints([_Isolate()])),
    ScribeRoute(pattern: '/slow', endpoints: Endpoints([_Slow()])),
    ScribeRoute(pattern: '/<name>', endpoints: Endpoints([_Isolate()])),
  ];

  @override
  Handler routes() => RouteTable(scribeRoutes()).call;
}

/// Serves [_App] in production, as the server `scribe build` generates.
Future<void> main() => const _App().run(const ProductionMode());
