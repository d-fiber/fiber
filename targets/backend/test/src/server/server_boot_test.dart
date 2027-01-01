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

import 'dart:convert';
import 'dart:io';

import 'package:fiber_backend/server.dart';
import 'package:fiber_backend/src/server/engine_table.dart';
import 'package:fiber_backend/src/server/server_isolate.dart';
import 'package:fiber_backend/src/server/shutdown.dart';
import 'package:test/test.dart';

import '../support/fake_server_services.dart';
import '../support/serving.dart';

String _required(String name) => Platform.environment[name] ?? (throw StateError('$name is not set'));

final class _App extends ScribeServer {
  final String greeting;

  const _App({this.greeting = 'hello'});

  @override
  Map<String, String> get fileVariables => {
    'GREETING_FROM_FILE': 'yes',
    'VALKEY_URL': _required('VALKEY_TEST_URL'),
    'DATABASE_URL': _required('DATABASE_TEST_URL'),
  };

  @override
  ServerServices get services => const FakeServerServices(isOpeningStores: true);

  @override
  Handler routes() => routesByPath({'/hello': (_) => Response(body: greeting)});
}

Future<Reply> _get({required int port, required String path}) async {
  final client = HttpClient();
  try {
    final request = await client.get(InternetAddress.loopbackIPv4.address, port, path);
    final response = await request.close();
    return Reply(status: response.statusCode, headers: const {}, body: await utf8.decodeStream(response));
  } finally {
    client.close(force: true);
  }
}

Matcher _answers(String body) =>
    isA<Reply>().having((reply) => reply.status, 'status', 200).having((reply) => reply.body, 'body', body);

void main() {
  group('ServerBoot', () {
    test('reads the variables of the file beside those of the process', () {
      final environment = const ServerBoot(_App()).initializeEnvironment();

      expect(environment.get<String?>('GREETING_FROM_FILE'), 'yes');
      expect(Environment.current, same(environment));
    });

    test('starts the services, then the engine, and answers the routes and the health checks', () async {
      const boot = ServerBoot(_App());
      final environment = boot.initializeEnvironment();
      await boot.initializeServices(
        environment: environment,
        address: InternetAddress.loopbackIPv4,
        port: 0,
        isolates: 1,
      );
      expect(boot.server.isInitialized.value, isTrue);

      final listening = await boot.start(InternetAddress.loopbackIPv4, port: 0, isDevelopment: false);
      addTearDown(() => shutDown(server: listening, grace: Duration.zero));

      expect(await _get(port: listening.port, path: '/hello'), _answers('hello'));
      expect((await _get(port: listening.port, path: '/_health/live')).status, 200);
      expect((await _get(port: listening.port, path: '/_health/ready')).status, 200);
      expect((await _get(port: listening.port, path: '/missing')).status, 404);
    });

    test('swaps the routes of a running server in place when it reloads', () async {
      const boot = ServerBoot(_App());
      boot.initializeEnvironment();
      final first = await boot.reload(running: null, address: InternetAddress.loopbackIPv4, port: 0);
      addTearDown(() => first.close(force: true));

      final second = await const ServerBoot(
        _App(greeting: 'again'),
      ).reload(running: first, address: InternetAddress.loopbackIPv4, port: 0);

      expect(second, same(first));
      expect(await _get(port: second.port, path: '/hello'), _answers('again'));
    });

    test('starts the engine anew when the server running is not one of the engine', () async {
      const boot = ServerBoot(_App());
      boot.initializeEnvironment();
      final plain = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);

      final started = await boot.reload(running: plain, address: InternetAddress.loopbackIPv4, port: 0);
      addTearDown(() => started.close(force: true));

      expect(started, isNot(same(plain)));
      expect(await _get(port: started.port, path: '/hello'), _answers('hello'));
    });

    test('serves the same routes from a second isolate attached to the engine', () async {
      const boot = ServerBoot(_App());
      final environment = boot.initializeEnvironment();
      await boot.initializeServices(
        environment: environment,
        address: InternetAddress.loopbackIPv4,
        port: 0,
        isolates: 2,
      );
      final listening = await boot.start(InternetAddress.loopbackIPv4, port: 0, isDevelopment: false, isolates: 2);
      final other = await ServerIsolate.spawn(
        server: boot.server,
        port: listening.port,
        isolates: 2,
        engineAddress: listening.engineAddress,
      );
      addTearDown(() => shutDown(server: listening, grace: Duration.zero));

      final replies = await Future.wait([
        for (var index = 0; index < 20; index++) _get(port: listening.port, path: '/hello'),
      ]);

      expect(replies, everyElement(_answers('hello')));
      await other.stop();
    });

    test('takes its tuning from the settings of the engine, not from its HttpServer', () async {
      const boot = ServerBoot(_App());
      boot.initializeEnvironment();
      final listening = await boot.start(InternetAddress.loopbackIPv4, port: 0, isDevelopment: true);
      addTearDown(() => listening.close(force: true));

      final requests = await listening.toList();

      expect(requests, isEmpty);
      expect(listening.connectionsInfo().active, 0);
      expect(listening.autoCompress, isFalse);
      expect(listening.serverHeader, isNull);
      expect(() => listening.autoCompress = true, throwsUnsupportedError);
      expect(() => listening.defaultResponseHeaders, throwsUnsupportedError);
      expect(() => listening.idleTimeout, throwsUnsupportedError);
      expect(() => listening.idleTimeout = Duration.zero, throwsUnsupportedError);
      expect(() => listening.serverHeader = 'scribe', throwsUnsupportedError);
      expect(() => listening.sessionTimeout = 1, throwsUnsupportedError);
    });

    test('keeps the bound on concurrent requests between 1 and 65536', () {
      expect(
        ServerBoot.maxConcurrentRequests(Environment.withFile(file: const {})),
        isPositive,
      );
      expect(
        ServerBoot.maxConcurrentRequests(
          Environment.withFile(file: const {'MAX_CONCURRENT_REQUESTS': '12'}),
        ),
        12,
      );
      expect(
        () => ServerBoot.maxConcurrentRequests(
          Environment.withFile(file: const {'MAX_CONCURRENT_REQUESTS': '0'}),
        ),
        throwsA(isA<ConfigurationError>()),
      );
    });

    test('lists the health checks and the metrics in the table of the engine', () {
      final table = EngineTable.of(boot: const ServerBoot(_App()), isDevelopment: true);

      expect(table.routes.map((route) => route.pattern), containsAll(['/_health/live', '/_health/ready', '/_metrics']));
    });
  });

  group(
    'ServerMode',
    () => test('serves development on the port given, production on 8080 by default', () {
      const development = DevelopmentMode(port: 4000, host: '127.0.0.1');
      const production = ProductionMode();

      expect(development.fallbackPort, 4000);
      expect(development.address, InternetAddress.loopbackIPv4);
      expect(const DevelopmentMode(port: 4000).address, InternetAddress.anyIPv6);
      expect(production.fallbackPort, 8080);
      expect(production.address, InternetAddress.anyIPv6);
    }),
  );
}
