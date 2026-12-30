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

import 'package:fiber_backend/server.dart';
import 'package:test/test.dart';

Uri _uri = Uri.parse('https://test.com/items');

Stream<List<int>> _endless() => StreamController<List<int>>().stream;

Request _streamed(Stream<List<int>> body) => Request(method: 'POST', uri: _uri, body: body);

Matcher _refused(RefusalKind kind) => isA<Refusal>().having((refusal) => refusal.kind, 'kind', kind);

void main() {
  group('the body of a request without a declared length', () {
    final maxBytes = Request.defaultMaxBodyBytes;
    final timeout = Request.defaultBodyTimeout;
    setUp(() {
      Request.defaultMaxBodyBytes = 4;
      Request.defaultBodyTimeout = const Duration(milliseconds: 50);
    });
    tearDown(() {
      Request.defaultMaxBodyBytes = maxBytes;
      Request.defaultBodyTimeout = timeout;
    });

    test('is refused as too large once it is read whole past the bound', () {
      final request = _streamed(Stream.fromIterable([utf8.encode('abc'), utf8.encode('def')]));

      expect(request.body(), throwsA(_refused(RefusalKind.tooLarge)));
    });

    test('is refused as too large once its stream goes past the bound', () {
      final request = _streamed(Stream.fromIterable([utf8.encode('abc'), utf8.encode('def')]));

      expect(request.bytes().toList(), throwsA(_refused(RefusalKind.tooLarge)));
    });

    test(
      'is refused when it is not read whole in time',
      () => expect(_streamed(_endless()).body(), throwsA(_refused(RefusalKind.invalid))),
    );

    test(
      'is refused when its stream does not end in time',
      () => expect(_streamed(_endless()).bytes().toList(), throwsA(_refused(RefusalKind.invalid))),
    );
  });

  group('a request', () {
    test('refuses an empty method', () => expect(() => Request(method: '', uri: _uri), throwsArgumentError));

    test('refuses a relative URL and one with a fragment', () {
      expect(() => Request(method: 'GET', uri: Uri.parse('/items')), throwsArgumentError);
      expect(() => Request(method: 'GET', uri: Uri.parse('https://test.com/items#top')), throwsArgumentError);
    });
  });

  group('a response', () {
    test('names the charset of a body encoded otherwise than in UTF-8', () async {
      final response = Response(body: 'café', encoding: latin1, headers: {'content-type': 'text/html'});

      expect(response.headers['content-type'], 'text/html; charset=iso-8859-1');
      expect(await response.body(), 'café');
    });

    test('keeps a content type that already names the charset of the body', () {
      final response = Response(
        body: 'café',
        encoding: latin1,
        headers: {'content-type': 'text/plain; charset=iso-8859-1'},
      );

      expect(response.headers['content-type'], 'text/plain; charset=iso-8859-1');
    });

    test('takes a list of bytes or a stream of them as a new body, and nothing else', () async {
      final response = Response(body: 'old');

      expect(await response.copyWith(body: <Object?>[104, 105]).body(), 'hi');
      expect(await response.copyWith(body: Stream<Object?>.value(utf8.encode('hi'))).body(), 'hi');
      expect(() => response.copyWith(body: 42), throwsArgumentError);
    });

    test('hands out its body once', () async {
      final response = Response(body: 'once');

      await response.bytes().drain<void>();

      expect(response.bytes, throwsStateError);
    });

    test(
      'refuses a header whose value is neither a string nor a list of strings',
      () => expect(() => Response(headers: {'x-count': 1}), throwsArgumentError),
    );
  });
}
