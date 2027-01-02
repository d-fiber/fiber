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

@TestOn('!windows')
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/light_process.dart';
import '../support/test_engine.dart';

void main() {
  useTestEngine();
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('opaldb_light'));
  tearDown(() => folder.deleteSync(recursive: true));

  test('gives what Process.runSync gives: both outputs and the exit code, in the folder, with the environment', () {
    // Arrange
    const arguments = ['-c', r'pwd; printf "é\n%s" "$HOME" >&2; exit 3'];
    final expected = Process.runSync('sh', arguments, workingDirectory: folder.path);

    // Act
    final result = runLight(executable: 'sh', arguments: arguments, folder: folder.path);

    // Assert
    expect(result.exitCode, 3);
    expect(result.exitCode, expected.exitCode);
    expect(result.stdout, expected.stdout);
    expect(result.stderr, expected.stderr);
  });

  test('keeps every argument whole, with its spaces and quotes', () {
    // Arrange
    const arguments = ['a b', '"c"', r'$d', ''];

    // Act
    final result = runLight(
      executable: 'sh',
      arguments: ['-c', r'for word in "$@"; do printf "[%s]" "$word"; done', 'sh', ...arguments],
      folder: folder.path,
    );

    // Assert
    expect(result.stdout, r'[a b]["c"][$d][]');
  });

  test('runs git in the folder, and gives the code git fails with', () {
    // Arrange
    runLight(executable: 'git', arguments: ['init', '--quiet'], folder: folder.path);

    // Act
    final inside = runLight(executable: 'git', arguments: ['rev-parse', '--show-toplevel'], folder: folder.path);
    final failed = runLight(executable: 'git', arguments: ['rev-parse', 'HEAD~9'], folder: folder.path);

    // Assert
    expect(p.equals(inside.stdout.trim(), folder.resolveSymbolicLinksSync()), isTrue);
    expect(failed.exitCode, 128);
    expect(failed.stderr, isNotEmpty);
  });

  test('throws as Process.runSync does in a folder that does not exist', () {
    // Arrange
    final missing = p.join(folder.path, 'none');

    // Act
    void run() => runLight(executable: 'git', arguments: ['status'], folder: missing);

    // Assert
    expect(run, throwsA(isA<ProcessException>()));
  });
}
