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

import 'package:caleb_ci/src/affected/affected_packages.dart';
import 'package:caleb_ci/src/affected/affected_report.dart';
import 'package:caleb_ci/src/affected/matrix.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:test/test.dart';

import '../support/sample_workspace.dart';

void main() {
  Map<String, Map<String, Object?>> entriesByName(AffectedReport report) {
    final matrix = jsonDecode(report.matrixJson) as Map<String, Object?>;
    final include = (matrix['include']! as List<Object?>)
        .cast<Map<String, Object?>>();
    return <String, Map<String, Object?>>{
      for (final entry in include) entry['name']! as String: entry,
    };
  }

  AffectedReport fullReport() {
    final workspace = sampleWorkspace();
    final affected = AffectedDetector(workspace).all(cause: 'test');
    final files = sampleFiles.keys.toSet();
    return AffectedReport.of(affected: affected, files: files);
  }

  test('a pure Dart package is fetched and tested with dart', () {
    // Arrange
    final report = fullReport();

    // Act
    final core = entriesByName(report)['core']!;

    // Assert
    expect(core['kind'], 'dart');
    expect(core['test_runner'], 'dart');
    expect(core['format_paths'], 'lib test');
    expect(core['has_example'], isFalse);
  });

  test('a Flutter package with a build_runner example is described', () {
    // Arrange
    final report = fullReport();

    // Act
    final widgets = entriesByName(report)['widgets']!;

    // Assert
    expect(widgets['kind'], 'flutter');
    expect(widgets['test_runner'], 'flutter');
    expect(widgets['example_kind'], 'flutter');
    expect(widgets['codegen'], 'build_runner');
    expect(widgets['codegen_path'], 'example');
    expect(widgets['codegen_commands'], 'dart run build_runner build');
    expect(widgets['format_paths'], 'lib test example/lib');
    expect(widgets['analyze_paths'], 'lib test');
  });

  test('a Flutter package tested with package:test runs flutter test', () {
    // Arrange
    final pubspec = Pubspec.parse(
      directory: 'packages/store',
      source:
          'name: store\ndependencies:\n  flutter:\n    sdk: flutter\n'
          'dev_dependencies:\n  test: ^1.26.0\n',
    );

    // Act
    final runner = TestRunner.of(
      pubspec: pubspec,
      files: const {'packages/store/test/store_test.dart'},
    );

    // Assert
    expect(runner, TestRunner.flutter);
  });

  test('a package without test file has no test runner', () {
    // Arrange
    final report = fullReport();

    // Act
    final lonely = entriesByName(report)['lonely']!;

    // Assert
    expect(lonely['test_runner'], 'none');
  });

  test('a plugin is native and needs sqlite3mc when its pubspec says so', () {
    // Arrange
    final report = fullReport();

    // Act
    final sensor = entriesByName(report)['sensor']!;

    // Assert
    expect(sensor['native'], isTrue);
    expect(sensor['sqlite3mc'], isTrue);
  });

  test('a plugin is built for each platform its example has', () {
    // Arrange
    final report = fullReport();

    // Act
    final native = jsonDecode(report.nativeMatrixJson) as Map<String, Object?>;

    // Assert
    final include = (native['include']! as List<Object?>)
        .cast<Map<String, Object?>>();
    expect(include.map((entry) => entry['platform']), <String>[
      'android',
      'linux',
    ]);
    expect(include.first['os'], 'ubuntu-latest');
    expect(include.first['unit_tests'], isTrue);
    expect(include.first['integration_tests'], isFalse);
    expect(include.last['unit_tests'], isFalse);
    expect(include.last['integration_tests'], isTrue);
  });

  test('a plugin runs the C++ tests of a group of its native code', () {
    // Arrange
    final workspace = sampleWorkspace();
    final affected = AffectedDetector(workspace).all(cause: 'test');
    final files = <String>{
      ...sampleFiles.keys,
      'packages/sensor/linux/daemon/test/daemon_plugin_test.cc',
    };

    // Act
    final report = AffectedReport.of(affected: affected, files: files);

    // Assert
    final linux = report.nativeEntries.singleWhere(
      (entry) => entry.platform == NativePlatform.linux,
    );
    expect(linux.unitTests, isTrue);
  });

  test('a plugin whose documentation alone changed is not built', () {
    // Arrange
    final workspace = sampleWorkspace();
    final affected = AffectedDetector(workspace)
        .detect(<String>['packages/sensor/README.md']);

    // Act
    final report = AffectedReport.of(
      affected: affected,
      files: sampleFiles.keys.toSet(),
    );

    // Assert
    expect(report.entries, hasLength(1));
    expect(report.nativeEntries, isEmpty);
  });

  test('the summary lists the packages and the native builds', () {
    // Arrange
    final report = fullReport();

    // Act
    final markdown = report.markdown;

    // Assert
    expect(markdown, contains('Full run: test.'));
    expect(markdown, contains('| `core` | `packages/core` | full run |'));
    expect(markdown, contains('`sensor` on android'));
  });
}
