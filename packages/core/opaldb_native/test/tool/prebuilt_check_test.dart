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

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../hook/src/engine.dart';
import '../../tool/src/prebuilt_check.dart';

void main() {
  final packageRoot = Directory.current.uri;

  test('every committed library matches the sources of native/', () {
    final states = prebuiltStates(packageRoot: packageRoot);
    expect(states, isNotEmpty);
    for (final state in states) {
      expect(state.isIntact, isTrue, reason: '${state.target} is damaged');
      expect(
        state.isFresh,
        isTrue,
        reason:
            '${state.target} was built from other sources: run '
            '`dart run tool/prebuilt.dart build ${state.target}`',
      );
    }
  });

  test('a change of a source changes the digest of the sources', () {
    final workspace = Directory.systemTemp.createTempSync('opaldb_sources');
    addTearDown(() => workspace.deleteSync(recursive: true));
    for (final name in ['Cargo.toml', 'Cargo.lock', 'rust-toolchain.toml']) {
      File(p.join(workspace.path, name)).writeAsStringSync(name);
    }
    final source = File(p.join(workspace.path, 'core', 'src', 'lib.rs'))
      ..createSync(recursive: true)
      ..writeAsStringSync('fn a() {}\n');
    File(p.join(workspace.path, 'core', 'Cargo.toml')).writeAsStringSync('');
    final test = File(p.join(workspace.path, 'core', 'tests', 'a.rs'))
      ..createSync(recursive: true)
      ..writeAsStringSync('');
    final digest = sourcesDigest(workspace.uri);
    test.writeAsStringSync('fn b() {}\n');
    expect(sourcesDigest(workspace.uri), digest);
    source.writeAsStringSync('fn a() {}\r\n');
    expect(sourcesDigest(workspace.uri), digest);
    source.writeAsStringSync('fn b() {}\n');
    expect(sourcesDigest(workspace.uri), isNot(digest));
  });

  test('names the desktop targets without a library', () {
    final root = Directory.systemTemp.createTempSync('opaldb_missing');
    addTearDown(() => root.deleteSync(recursive: true));
    expect(missingTargets(packageRoot: root.uri), EngineTarget.desktop);
  });
}
