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

import 'package:fiber_lint/src/fixer/analysis_run.dart';
import 'package:fiber_lint/src/fixer/reported_diagnostic.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test('a line with a brace before the report is skipped', () {
    // Arrange
    const output = 'Warning: the option {strict} is unknown.\n{"version":1,"diagnostics":[]}\n';

    // Act
    final report = AnalysisRun.reportOf(output);

    // Assert
    expect(report, '{"version":1,"diagnostics":[]}\n');
  });

  test('an output without a report gives none', () {
    // Act
    final report = AnalysisRun.reportOf('Error: no pubspec.yaml found.\n');

    // Assert
    expect(report, isNull);
  });

  group('targetsOf', () {
    late Directory root;

    setUp(() => root = Directory.systemTemp.createTempSync('analysis_run_'));
    tearDown(() => root.deleteSync(recursive: true));

    void write(String path) => File(p.join(root.path, path))
      ..parent.createSync(recursive: true)
      ..writeAsStringSync('');

    test('the packages the package holds are left out', () {
      // Arrange
      <String>[
        'pubspec.yaml',
        'README.md',
        'main.dart',
        'lib/tasks.dart',
        'test/tasks_test.dart',
        'example/pubspec.yaml',
        'example/lib/main.dart',
        'tool/run.dart',
        'tool/devtools/pubspec.yaml',
        'tool/devtools/lib/panel.dart',
        '.dart_tool/package_config.json',
        'build/out.dart',
        'fonts/icons.ttf',
      ].forEach(write);

      // Act
      final targets = AnalysisRun.targetsOf(root);

      // Assert
      expect(targets, <String>['lib', 'main.dart', 'test', p.join('tool', 'run.dart')]);
    });

    test('a package without another inside is named by its folders', () {
      // Arrange
      write('pubspec.yaml');
      write('lib/tasks.dart');
      write('bin/fix.dart');

      // Act
      final targets = AnalysisRun.targetsOf(root);

      // Assert
      expect(targets, <String>['bin', 'lib']);
    });
  });

  group('isSame', () {
    const first = ReportedDiagnostic(code: 'prefer_arrow_body', path: '/a.dart', offset: 1, length: 2);
    const second = ReportedDiagnostic(code: 'guard_on_one_line', path: '/b.dart', offset: 3, length: 4);

    test('the same diagnostics in another order agree', () {
      // Act
      final isSame = AnalysisRun.isSame(
        first: <ReportedDiagnostic>[first, second],
        second: <ReportedDiagnostic>[second, first],
      );

      // Assert
      expect(isSame, isTrue);
    });

    test('a run that lost a diagnostic does not agree', () {
      // Act
      final isSame = AnalysisRun.isSame(
        first: <ReportedDiagnostic>[first, second],
        second: <ReportedDiagnostic>[first],
      );

      // Assert
      expect(isSame, isFalse);
    });
  });

  group('nestedPackagesOf', () {
    late Directory root;

    setUp(() => root = Directory.systemTemp.createTempSync('analysis_run_'));
    tearDown(() => root.deleteSync(recursive: true));

    test('the nearest packages held are found, out of hidden and build folders', () {
      // Arrange
      for (final path in <String>[
        'pubspec.yaml',
        'example/pubspec.yaml',
        'example/services/pubspec.yaml',
        'tool/devtools/pubspec.yaml',
        '.dart_tool/cache/pubspec.yaml',
        'build/ios/app/pubspec.yaml',
      ]) {
        File(p.join(root.path, path))
          ..parent.createSync(recursive: true)
          ..writeAsStringSync('');
      }

      // Act
      final packages = AnalysisRun.nestedPackagesOf(root);

      // Assert
      expect(
        <String>[for (final package in packages) p.relative(package.path, from: root.path)],
        <String>['example', p.join('tool', 'devtools')],
      );
    });
  });
}
