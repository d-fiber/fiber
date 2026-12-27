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

import 'package:fiber_lint/fiber_lint.dart';
import 'package:fiber_lint/fixer.dart';
import 'package:fiber_lint/src/fixer/analysis_run.dart';
import 'package:fiber_lint/src/fixer/package_options.dart';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../support/final_locals.dart';

/// The code of a file `dart analyze` reports: a compile error.
const String _brokenCode = "int broken = 'not an int';\n";

/// The options of a folder of `dart fix` fixtures: formatter only, which
/// makes the folder a context root of its own.
const String _fixtureOptions = 'formatter:\n  page_width: 120\n';

void _write({required Directory root, required Map<String, String> files}) {
  for (final entry in files.entries) {
    File(p.join(root.path, entry.key))
      ..createSync(recursive: true)
      ..writeAsStringSync(entry.value);
  }
}

/// A package shaped like fiber_parity: `test_fixes/` with options of its
/// own, a package `test_fixes/x`, and a broken file in each, the root
/// options holding [options].
Directory _parityLike({required Directory root, required String options}) {
  final package = Directory(p.join(root.path, 'parity_like'));
  _write(
    root: package,
    files: <String, String>{
      'pubspec.yaml': 'name: parity_like\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
      'analysis_options.yaml': options,
      'lib/parity_like.dart': 'const int answer = 42;\n',
      'test_fixes/analysis_options.yaml': _fixtureOptions,
      'test_fixes/props_value.dart': _brokenCode,
      'test_fixes/x/pubspec.yaml': 'name: x\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
      'test_fixes/x/lib/through_mobile.dart': _brokenCode,
    },
  );
  for (final folder in <String>['', 'test_fixes/x']) {
    Process.runSync(Platform.resolvedExecutable, <String>[
      'pub',
      'get',
      '--offline',
    ], workingDirectory: p.join(package.path, folder));
  }
  return package;
}

/// The number of diagnostics `dart analyze .` reports in [package].
int _analyzerCount(Directory package) {
  final result = Process.runSync(Platform.resolvedExecutable, <String>[
    'analyze',
    '--format=json',
    '.',
  ], workingDirectory: package.path);
  return RegExp('"code":').allMatches(AnalysisRun.reportOf(result.stdout as String) ?? '').length;
}

void main() {
  late Directory root;
  final lints = <Lint>[Lint(rule: FinalLocals())];

  setUp(() => root = Directory(Directory.systemTemp.createTempSync('excludes_').resolveSymbolicLinksSync()));
  tearDown(() => root.deleteSync(recursive: true));

  test('an excluded folder with options of its own gives what dart analyze gives: nothing', () async {
    // Arrange
    final package = _parityLike(root: root, options: 'analyzer:\n  exclude:\n    - test_fixes/**\n');

    // Act
    final diagnostics = await AnalysisRun(package).diagnostics();
    final code = await runCheckCommand(arguments: const <String>[], lints: lints, directory: package);

    // Assert
    expect(diagnostics, isEmpty);
    expect(_analyzerCount(package), 0);
    expect(code, noFindingExitCode);
  });

  test('a folder and a package that are not excluded are still checked', () async {
    // Arrange
    final package = _parityLike(root: root, options: 'linter:\n  rules:\n    - unawaited_futures\n');

    // Act
    final diagnostics = await AnalysisRun(package).diagnostics();
    final code = await runCheckCommand(arguments: const <String>[], lints: lints, directory: package);

    // Assert
    expect(<String>[for (final diagnostic in diagnostics) p.basename(diagnostic.path)]..sort(), <String>[
      'props_value.dart',
      'through_mobile.dart',
    ]);
    expect(code, findingsExitCode);
  });

  test('only the nested package is excluded: the root files are still checked', () async {
    // Arrange
    final package = _parityLike(root: root, options: 'analyzer:\n  exclude:\n    - test_fixes/x/**\n');

    // Act
    final diagnostics = await AnalysisRun(package).diagnostics();

    // Assert
    expect(<String>[for (final diagnostic in diagnostics) p.basename(diagnostic.path)], <String>['props_value.dart']);
    expect(AnalysisRun.nestedPackagesOf(package), isEmpty);
  });

  test('the excludes of a nested package still apply inside it', () async {
    // Arrange
    final package = _parityLike(root: root, options: 'linter:\n  rules:\n    - unawaited_futures\n');
    _write(
      root: package,
      files: <String, String>{'test_fixes/x/analysis_options.yaml': 'analyzer:\n  exclude:\n    - lib/**\n'},
    );

    // Act
    final diagnostics = await AnalysisRun(package).diagnostics();

    // Assert
    expect(<String>[for (final diagnostic in diagnostics) p.basename(diagnostic.path)], <String>['props_value.dart']);
  });

  test('the targets and the nested packages leave the excluded paths out', () {
    // Arrange
    final package = _parityLike(root: root, options: 'analyzer:\n  exclude:\n    - test_fixes/**\n');

    // Act
    final targets = AnalysisRun.targetsOf(package);
    final packages = AnalysisRun.nestedPackagesOf(package);

    // Assert
    expect(targets, <String>['lib']);
    expect(packages, isEmpty);
  });

  test('the excludes are read through an include, and only from the own options of the package', () {
    // Arrange
    _write(
      root: root,
      files: <String, String>{
        'with_include/analysis_options.yaml': 'include: shared.yaml\n',
        'with_include/shared.yaml': 'analyzer:\n  exclude:\n    - generated/**\n    - 3\n',
        'analysis_options.yaml': 'analyzer:\n  exclude:\n    - lib/**\n',
        'without_options/pubspec.yaml': 'name: without_options\n',
      },
    );
    final withInclude = Directory(p.join(root.path, 'with_include'));

    // Act
    final globs = excludedGlobsOf(withInclude);
    final isGeneratedExcluded = isExcluded(
      path: p.join(withInclude.path, 'generated', 'a.dart'),
      package: withInclude,
      globs: globs,
    );
    final isLibExcluded = isExcluded(
      path: p.join(withInclude.path, 'lib', 'a.dart'),
      package: withInclude,
      globs: globs,
    );
    final withoutOptions = excludedGlobsOf(Directory(p.join(root.path, 'without_options')));

    // Assert
    expect(isGeneratedExcluded, isTrue);
    expect(isLibExcluded, isFalse);
    expect(withoutOptions, isEmpty);
  });
}
