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

import 'dart:io';

import 'package:fiber_backend/server.dart';
import 'package:fiber_backend/src/http/auth/account_authentication.dart';
import 'package:fiber_backend/src/http/serving_services.dart';
import 'package:fiber_backend/testing.dart';

import '../../support/fake_server_services.dart';
import '../../support/serving.dart';

final class _Me extends Get<void> {
  @override
  AllowedCaller get caller => AllowedCaller.authenticated;

  @override
  RateLimit? get rateLimit => null;

  @override
  Future<Result> call(RequestContext<void> context) async => Ok(value: '${context.caller.account?.id}');
}

Response _describe(RequestContext context) => Response(
  body: switch (RequestScope.current?.caller) {
    AuthenticatedCaller(:final id, :final role) => '$role $id',
    _ => 'anonymous',
  },
);

const _caller = AuthenticatedCaller(id: 'acc-1', role: 'user', sessionId: 'session-1');

void main() {
  final pipeline = const Pipeline().addMiddleware(requestScope()).addMiddleware(accountAuthentication());

  setUp(() async {
    await Valkey.initialize(Platform.environment['VALKEY_TEST_URL'] ?? '');
    RateLimiter.initialize();
    ServingServices.current = const FakeServerServices(callers: {'a-valid-token': _caller});
  });

  tearDown(() async {
    ServingServices.forget();
    RateLimiter.port = null;
    RateLimiter.peekPort = null;
    RateLimiter.refundPort = null;
    await Valkey.dispose();
  });

  test('records the caller of a valid access token', () async {
    // Arrange
    final handler = pipeline.addHandler(_describe);

    // Act
    final reply = await send(
      handler: handler,
      method: 'GET',
      path: '/',
      headers: {'authorization': 'Bearer a-valid-token'},
    );

    // Assert
    expect(reply.body, 'user acc-1');
  });

  test('lets a request without a bearer token through, anonymous', () async {
    // Arrange
    final handler = pipeline.addHandler(_describe);

    // Act
    final replies = [
      await send(handler: handler, method: 'GET', path: '/'),
      await send(handler: handler, method: 'GET', path: '/', headers: {'authorization': 'Basic YWRhOnNlY3JldA=='}),
    ];

    // Assert
    expect(replies.map((reply) => reply.status), [200, 200]);
    expect(replies.map((reply) => reply.body), ['anonymous', 'anonymous']);
  });

  test('answers 401 to a token the services do not accept', () async {
    // Arrange
    final handler = pipeline.addHandler(_describe);

    // Act
    final reply = await send(handler: handler, method: 'GET', path: '/', headers: {'authorization': 'Bearer garbage'});

    // Assert
    expect(reply.status, 401);
  });

  test('opens a route for accounts to the bearer of a session only', () async {
    // Arrange
    final handler = pipeline.addHandler(Endpoints([_Me()]).call);

    // Act
    final anonymous = await send(handler: handler, method: 'GET', path: '/');
    final reply = await send(
      handler: handler,
      method: 'GET',
      path: '/',
      headers: {'authorization': 'Bearer a-valid-token'},
    );

    // Assert
    expect(anonymous.status, 401);
    expect(reply.status, 200);
    expect(reply.body, 'acc-1');
  });
}
