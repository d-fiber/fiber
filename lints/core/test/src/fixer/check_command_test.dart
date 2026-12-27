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

import 'package:fiber_lint/fiber_lint.dart';
import 'package:fiber_lint/fixer.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../support/final_locals.dart';

const String _infoRules = 'linter:\n  rules:\n    - prefer_final_locals\n';

Directory _package(Map<String, String> files) {
  final directory = Directory(Directory.systemTemp.createTempSync('check_command_').resolveSymbolicLinksSync());
  final all = <String, String>{
    'pubspec.yaml': 'name: sample\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
    'analysis_options.yaml': _infoRules,
    ...files,
  };
  for (final entry in all.entries) {
    File(p.join(directory.path, entry.key))
      ..createSync(recursive: true)
      ..writeAsStringSync(entry.value);
  }
  Process.runSync(Platform.resolvedExecutable, <String>['pub', 'get', '--offline'], workingDirectory: directory.path);
  return directory;
}

/// A function whose local is a warning, `unused_local_variable`.
const String _unusedLocal = 'void run() {\n  final value = 1;\n}\n';

/// A function whose local is an info, `prefer_final_locals`.
const String _varLocal = 'int twice(int value) {\n  var result = value * 2;\n  return result;\n}\n';

void main() {
  final current = Directory.current;
  late Directory directory;

  tearDown(() => directory.deleteSync(recursive: true));

  test('a clean package exits with 0', () async {
    // Arrange
    directory = _package(const <String, String>{'lib/main.dart': 'const int answer = 42;\n'});

    // Act
    final code = await runCheckCommand(arguments: const <String>[], lints: commonLints, directory: directory);

    // Assert
    expect(code, noFindingExitCode);
  });

  test('a warning is a finding, so the check exits with 1 and changes nothing', () async {
    // Arrange
    directory = _package(const <String, String>{'lib/main.dart': _unusedLocal});

    // Act
    final code = await runCheckCommand(arguments: const <String>[], lints: commonLints, directory: directory);

    // Assert
    expect(code, findingsExitCode);
    expect(File(p.join(directory.path, 'lib/main.dart')).readAsStringSync(), _unusedLocal);
  });

  test('an info is a finding only with --fatal-infos', () async {
    // Arrange
    directory = _package(const <String, String>{'lib/main.dart': _varLocal});

    // Act
    final plain = await runCheckCommand(arguments: const <String>[], lints: commonLints, directory: directory);
    final fatal = await runCheckCommand(
      arguments: const <String>['--fatal-infos'],
      lints: commonLints,
      directory: directory,
    );

    // Assert
    expect(plain, noFindingExitCode);
    expect(fatal, findingsExitCode);
  });

  test('an info of a rule of the plugin is a finding', () async {
    // Arrange
    directory = _package(const <String, String>{'lib/main.dart': _varLocal});

    // Act
    final code = await runCheckCommand(
      arguments: const <String>[],
      lints: <Lint>[Lint(rule: FinalLocals())],
      directory: directory,
    );

    // Assert
    expect(code, findingsExitCode);
  });

  test('only the targets are checked', () async {
    // Arrange
    directory = _package(const <String, String>{
      'lib/clean.dart': 'const int answer = 42;\n',
      'tool/run.dart': _unusedLocal,
    });

    // Act
    final code = await runCheckCommand(arguments: const <String>['lib'], lints: commonLints, directory: directory);

    // Assert
    expect(code, noFindingExitCode);
  });

  test('a package held inside is checked from the root', () async {
    // Arrange
    directory = _package(const <String, String>{
      'lib/main.dart': 'const int answer = 42;\n',
      'example/pubspec.yaml': 'name: sample_example\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
      'example/lib/main.dart': _unusedLocal,
    });
    Process.runSync(Platform.resolvedExecutable, <String>[
      'pub',
      'get',
      '--offline',
    ], workingDirectory: p.join(directory.path, 'example'));

    // Act
    final findings = await LintChecker(directory: directory, lints: commonLints).check();

    // Assert
    expect(findings.single.path, p.join(directory.path, 'example', 'lib', 'main.dart'));
  });

  test('a target that does not exist exits with 2', () async {
    // Arrange
    directory = _package(const <String, String>{});

    // Act
    final code = await runCheckCommand(
      arguments: const <String>['lib/missing.dart'],
      lints: commonLints,
      directory: directory,
    );

    // Assert
    expect(code, failureExitCode);
  });

  test('a target out of the package exits with 2', () async {
    // Arrange
    directory = _package(const <String, String>{});

    // Act
    final code = await runCheckCommand(arguments: const <String>['..'], lints: commonLints, directory: directory);

    // Assert
    expect(code, failureExitCode);
  });

  test('an unknown option exits with 2', () async {
    // Arrange
    directory = _package(const <String, String>{});

    // Act
    final code = await runCheckCommand(arguments: const <String>['--fix'], lints: commonLints, directory: directory);

    // Assert
    expect(code, failureExitCode);
  });

  test('the help exits with 0', () async {
    // Arrange
    directory = _package(const <String, String>{});

    // Act
    final code = await runCheckCommand(arguments: const <String>['--help'], lints: commonLints, directory: directory);

    // Assert
    expect(code, noFindingExitCode);
  });

  test('the executable prints each finding with its place, then their count', () async {
    // Arrange
    directory = _package(const <String, String>{'lib/main.dart': _unusedLocal});

    // Act
    final result = await Process.run(Platform.resolvedExecutable, <String>[
      p.join(current.path, 'bin', 'check.dart'),
    ], workingDirectory: directory.path);

    // Assert
    expect(result.exitCode, findingsExitCode);
    expect(result.stdout, contains('lib/main.dart:2:9  warning  unused_local_variable  '));
    expect(result.stdout, contains('1 finding in 1 file.'));
  });

  test('the executable prints the findings as JSON', () async {
    // Arrange
    directory = _package(const <String, String>{'lib/main.dart': _unusedLocal});

    // Act
    final result = await Process.run(Platform.resolvedExecutable, <String>[
      p.join(current.path, 'bin', 'check.dart'),
      '--format=json',
    ], workingDirectory: directory.path);

    // Assert
    expect(result.exitCode, findingsExitCode);
    expect(jsonDecode(result.stdout as String), <String, Object?>{
      'findings': <Object?>[
        <String, Object?>{
          'path': p.join(directory.path, 'lib', 'main.dart'),
          'line': 2,
          'column': 9,
          'severity': 'warning',
          'code': 'unused_local_variable',
          'message': isA<String>(),
        },
      ],
    });
  });

  test('the executable says when there is no finding', () async {
    // Arrange
    directory = _package(const <String, String>{'lib/main.dart': 'const int answer = 42;\n'});

    // Act
    final result = await Process.run(Platform.resolvedExecutable, <String>[
      p.join(current.path, 'bin', 'check.dart'),
    ], workingDirectory: directory.path);

    // Assert
    expect(result.exitCode, noFindingExitCode);
    expect(result.stdout, contains('No findings.'));
  });
}
