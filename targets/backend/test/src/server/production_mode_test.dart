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

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:meta/meta.dart';
import 'package:test/test.dart';

import '../support/executable.dart';

String _required(String name) => Platform.environment[name] ?? (throw StateError('$name is not set'));

Future<int> _freePort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}

final class _Started {
  final Process process;
  final int port;
  final StringBuffer output;

  _Started({required this.process, required this.port, required this.output});

  Future<Map<String, Object?>> state() => read('/state');

  Future<Map<String, Object?>> database() => read('/database');

  Future<Map<String, Object?>> read(String path) async {
    final client = HttpClient();
    try {
      final request = await client.get('127.0.0.1', port, path);
      final response = await request.close();
      return jsonDecode(await utf8.decodeStream(response)) as Map<String, Object?>;
    } finally {
      client.close(force: true);
    }
  }

  /// The isolates that answered [count] GETs of [path], each on its own
  /// connection, sent eight at a time so the connections never outgrow
  /// the backlog of the listening socket, 128 on macOS.
  Future<Set<int>> isolatesOf({required String path, required int count}) async {
    final isolates = <int>{};
    for (var sent = 0; sent < count; sent += 8) {
      isolates.addAll(
        await Future.wait([
          for (var request = sent; request < count && request < sent + 8; request++) isolateOf(path),
        ]),
      );
    }
    return isolates;
  }

  Future<int> isolateOf(String path) async {
    final client = HttpClient();
    try {
      final request = await client.get('127.0.0.1', port, path);
      request.persistentConnection = false;
      final response = await request.close();
      expect(response.statusCode, 200, reason: path);
      return jsonDecode(await utf8.decodeStream(response)) as int;
    } finally {
      client.close(force: true);
    }
  }

  Future<int> statusOf(String path) async {
    final client = HttpClient();
    try {
      final request = await client.get('127.0.0.1', port, path);
      request.headers.host = 'localhost';
      final response = await request.close();
      await response.drain<void>();
      return response.statusCode;
    } finally {
      client.close(force: true);
    }
  }

  Future<_Fetched> fetch({required String path, Map<String, String> headers = const {}}) async {
    final client = HttpClient();
    try {
      final request = await client.get('127.0.0.1', port, path);
      headers.forEach(request.headers.set);
      final response = await request.close();
      return _Fetched(status: response.statusCode, body: await utf8.decodeStream(response));
    } finally {
      client.close(force: true);
    }
  }

  Future<int> stop() {
    process.kill();
    return process.exitCode;
  }
}

/// The executable of `test/src/support/project_server.dart`, built once
/// for the suite.
late final String _projectServer;

Future<Process> _launch({
  required Map<String, String> variables,
  required int port,
  bool isQueueDeclared = false,
  bool isRoleDeclared = false,
  String? migrationOwner,
}) => Process.start(
  _projectServer,
  [
    if (isQueueDeclared) '--queue',
    if (isRoleDeclared) '--role',
    if (migrationOwner != null) ...['--migrate', migrationOwner],
  ],
  includeParentEnvironment: false,
  environment: {
    'HOME': ?Platform.environment['HOME'],
    'PUB_CACHE': ?Platform.environment['PUB_CACHE'],
    'PATH': ?Platform.environment['PATH'],
    'PORT': '$port',
    'VALKEY_URL': _required('VALKEY_TEST_URL'),
    'DATABASE_URL': _required('DATABASE_TEST_URL'),
    ...variables,
  },
);

Future<_Started> _start({
  required Map<String, String> variables,
  bool isQueueDeclared = false,
  bool isRoleDeclared = false,
  String? migrationOwner,
}) async {
  final port = await _freePort();
  final process = await _launch(
    variables: variables,
    isQueueDeclared: isQueueDeclared,
    isRoleDeclared: isRoleDeclared,
    migrationOwner: migrationOwner,
    port: port,
  );
  addTearDown(process.kill);
  final output = StringBuffer();
  final listening = Completer<void>();
  process.stdout.transform(utf8.decoder).listen((chunk) {
    output.write(chunk);
    if (!listening.isCompleted && output.toString().contains('Running on')) {
      listening.complete();
    }
  });
  process.stderr.transform(utf8.decoder).listen(output.write);
  unawaited(
    process.exitCode.then((code) {
      if (!listening.isCompleted) {
        listening.completeError(
          StateError('the server exited with $code:\n$output'),
        );
      }
    }),
  );
  await listening.future;
  return _Started(process: process, port: port, output: output);
}

/// The exit code of a server that refused to start, and what it wrote.
final class _Refusal {
  final int code;
  final String output;

  const _Refusal({required this.code, required this.output});
}

/// The status and the body of an answer of a started server.
@immutable
final class _Fetched {
  final int status;
  final String body;

  const _Fetched({required this.status, required this.body});

  @override
  bool operator ==(Object other) => other is _Fetched && other.status == status && other.body == body;

  @override
  int get hashCode => Object.hash(status, body);

  @override
  String toString() => '$status $body';
}

Future<_Refusal> _refusal({
  required Map<String, String> variables,
  bool isQueueDeclared = false,
  bool isRoleDeclared = false,
}) async {
  final process = await _launch(
    variables: variables,
    isQueueDeclared: isQueueDeclared,
    isRoleDeclared: isRoleDeclared,
    port: await _freePort(),
  );
  addTearDown(process.kill);
  final output = StringBuffer();
  final stdoutDone = process.stdout.transform(utf8.decoder).forEach(output.write);
  final stderrDone = process.stderr.transform(utf8.decoder).forEach(output.write);
  final code = await process.exitCode.timeout(const Duration(minutes: 1));
  await Future.wait([stdoutDone, stderrDone]);
  return _Refusal(code: code, output: output.toString());
}

const _slow = Timeout(Duration(minutes: 2));

const _metricsToken = 'a-metrics-token-of-thirty-two-chars';

void main() {
  setUpAll(() async => _projectServer = await buildExecutable('test/src/support/isolates_server.dart'));

  group('ProductionMode on several isolates', () {
    test('answers from every isolate on one port', () async {
      final server = await _start(variables: {'ISOLATES': '4'});

      final isolates = await server.isolatesOf(path: '/isolate', count: 200);

      expect(isolates, hasLength(4));
      expect(server.output.toString(), contains('"isolates":4'));
      expect(await server.stop(), 0, reason: '${server.output}');
    }, timeout: _slow);

    test('answers the health probes before any route', () async {
      final server = await _start(variables: {'ISOLATES': '2'});

      expect(await server.fetch(path: '/_health/live'), const _Fetched(status: 200, body: '{"status":"live"}'));
      expect(await server.fetch(path: '/_health/ready'), const _Fetched(status: 200, body: '{"status":"ready"}'));
      expect((await server.fetch(path: '/_health/deep')).status, 404);
      expect(await server.stop(), 0, reason: '${server.output}');
    }, timeout: _slow);

    test('lets go at once of a probe or a scrape that announces a body it '
        'does not send', () async {
      final server = await _start(variables: {'ISOLATES': '1'});

      for (final path in ['/_health/live', '/_health/ready', '/_metrics']) {
        final stopwatch = Stopwatch()..start();
        final socket = await Socket.connect('127.0.0.1', server.port);
        socket.write(
          'POST $path HTTP/1.1\r\nHost: localhost\r\n'
          'Content-Length: 100\r\n\r\nx',
        );
        final answer = await utf8.decodeStream(socket).timeout(const Duration(seconds: 20), onTimeout: () => '');
        socket.destroy();

        expect(answer, startsWith('HTTP/1.1 4'), reason: path);
        expect(
          stopwatch.elapsed,
          lessThan(const Duration(seconds: 10)),
          reason: path,
        );
      }
      expect(await server.stop(), 0, reason: '${server.output}');
    }, timeout: _slow);

    test('answers the metrics of every isolate, by route pattern, to the '
        'bearer of METRICS_TOKEN only', () async {
      final server = await _start(
        variables: {
          'ISOLATES': '4',
          'METRICS_TOKEN': _metricsToken,
        },
      );
      final isolates = {
        ...await Future.wait([
          for (var request = 0; request < 40; request++) server.isolateOf('/todos'),
        ]),
      };

      final scrape = await server.fetch(
        path: '/_metrics',
        headers: {'authorization': 'Bearer $_metricsToken'},
      );

      expect(isolates.length, greaterThan(1));
      expect(scrape.status, 200);
      expect(
        scrape.body,
        contains(
          'scribe_http_requests_total{method="GET",route="/<name>",'
          'status="2xx"} 40',
        ),
      );
      expect(scrape.body, isNot(contains('/_health')));
      expect((await server.fetch(path: '/_metrics')).status, 404);
      expect(await server.stop(), 0, reason: '${server.output}');
    }, timeout: _slow);

    test('serves the routes behind CORS and the security headers, and the '
        'probes without them', () async {
      final server = await _start(
        variables: {
          'ISOLATES': '1',
          'CORS_ORIGINS': 'https://app.example.com',
        },
      );
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      Future<HttpClientResponse> preflight(String origin) async {
        final request = await client.open(
          'OPTIONS',
          '127.0.0.1',
          server.port,
          '/todos',
        );
        request.headers
          ..set('origin', origin)
          ..set('access-control-request-method', 'GET');
        final response = await request.close();
        await response.drain<void>();
        return response;
      }

      final route = await client.get('127.0.0.1', server.port, '/todos');
      route.headers.set('origin', 'https://app.example.com');
      final routed = await route.close();
      await routed.drain<void>();
      final probe = await (await client.get(
        '127.0.0.1',
        server.port,
        '/_health/live',
      )).close();
      await probe.drain<void>();
      final allowed = await preflight('https://app.example.com');
      final foreign = await preflight('https://evil.example.com');

      expect(routed.statusCode, 200);
      expect(
        routed.headers.value('content-security-policy'),
        "default-src 'none'; frame-ancestors 'none'; base-uri 'none'; "
        "form-action 'none'",
      );
      expect(
        routed.headers.value('access-control-allow-origin'),
        'https://app.example.com',
      );
      expect(probe.headers.value('content-security-policy'), isNull);
      expect(allowed.statusCode, 204);
      expect(foreign.statusCode, 403);
      expect(await server.stop(), 0, reason: '${server.output}');
    }, timeout: _slow);

    test('refuses to start with MAX_CONCURRENT_REQUESTS out of 1 to 65536 or '
        'a CORS_ORIGINS that is not an origin', () async {
      final cap = await _refusal(
        variables: const {
          'MAX_CONCURRENT_REQUESTS': '0',
        },
      );
      final capCode = cap.code;
      final capOutput = cap.output;
      final cors = await _refusal(
        variables: const {
          'CORS_ORIGINS': '*',
        },
      );
      final corsCode = cors.code;
      final corsOutput = cors.output;

      expect(capCode, isNot(0));
      expect(capOutput, contains('MAX_CONCURRENT_REQUESTS'));
      expect(capOutput, isNot(contains('Running on')));
      expect(corsCode, isNot(0));
      expect(corsOutput, contains('CORS_ORIGINS'));
      expect(corsOutput, isNot(contains('Running on')));
    }, timeout: _slow);

    test('refuses to start with a METRICS_TOKEN under 32 characters, without '
        'quoting it', () async {
      final refusal = await _refusal(
        variables: const {
          'METRICS_TOKEN': 'short-token-4b1e',
        },
      );
      final code = refusal.code;
      final output = refusal.output;

      expect(code, isNot(0));
      expect(output, contains('METRICS_TOKEN'));
      expect(output, isNot(contains('short-token-4b1e')));
      expect(output, isNot(contains('Running on')));
    }, timeout: _slow);

    test('never lets a route answer the path of alchemy', () async {
      final server = await _start(variables: {'ISOLATES': '1'});

      expect(await server.statusOf('/todos'), 200);
      expect(await server.statusOf('/_alchemy'), 404);
      expect(await server.statusOf('/_alchemy/'), 404);
      expect(await server.stop(), 0, reason: '${server.output}');
    }, timeout: _slow);

    test(
      'answers a path no route serves and a method a route does not with the '
      'JSON of the engine',
      () async {
        final server = await _start(variables: {'ISOLATES': '1'});
        final client = HttpClient();
        addTearDown(() => client.close(force: true));
        final post = await (await client.post(
          '127.0.0.1',
          server.port,
          '/isolate',
        )).close();

        expect(
          await server.fetch(path: '/a/b'),
          const _Fetched(
            status: 404,
            body: '{"error":{"kind":"missing","message":"Route not found."}}',
          ),
        );
        expect(post.statusCode, 405);
        expect(post.headers.value('allow'), 'GET, HEAD');
        expect(
          await utf8.decodeStream(post),
          '{"error":{"kind":"methodNotAllowed",'
          '"message":"This route does not answer this method."}}',
        );
        expect(await server.stop(), 0, reason: '${server.output}');
      },
      timeout: _slow,
    );

    test('serves on one isolate with ISOLATES=1', () async {
      final server = await _start(variables: {'ISOLATES': '1'});

      final isolates = {
        for (var request = 0; request < 20; request++) await server.isolateOf('/isolate'),
      };

      expect(isolates, hasLength(1));
      expect(await server.stop(), 0, reason: '${server.output}');
    }, timeout: _slow);

    test('finishes the requests in flight on every isolate, then exits 0 on '
        'SIGTERM', () async {
      final server = await _start(variables: {'ISOLATES': '3'});
      final requests = [
        for (var request = 0; request < 24; request++) server.isolateOf('/slow'),
      ];
      await Future<void>.delayed(const Duration(milliseconds: 300));

      final exitCode = server.stop();

      expect((await Future.wait(requests)).toSet(), hasLength(greaterThan(1)));
      expect(await exitCode, 0, reason: '${server.output}');
    }, timeout: _slow);
  });
}
