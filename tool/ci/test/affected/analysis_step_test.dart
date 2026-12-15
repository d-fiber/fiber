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

import 'package:caleb_ci/src/affected/affected_packages.dart';
import 'package:caleb_ci/src/affected/analysis_step.dart';
import 'package:caleb_ci/src/affected/matrix.dart';
import 'package:caleb_ci/src/affected/package_overrides.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/sample_workspace.dart';

void main() {
  List<AnalysisStep> stepsOf(String name) {
    final package = sampleWorkspace().named(name)!;
    final entry = MatrixEntry.of(
      affected: AffectedPackage(package: package, reason: AffectedReason.fullRun),
      files: sampleFiles.keys.toSet(),
    );
    return AnalysisStep.of(entry);
  }

  test('a Flutter package and its example fetch with flutter and are analyzed with dart', () {
    // Act
    final steps = stepsOf('widgets');

    // Assert
    expect(steps.map((step) => step.directory), <String>['packages/widgets', 'packages/widgets/example']);
    expect(steps.first.fetchCommands, <List<String>>[
      <String>['flutter', 'pub', 'get'],
    ]);
    expect(steps.first.analyzeCommand, <String>['dart', 'analyze', '--fatal-infos', 'lib', 'test']);
    expect(steps.last.analyzeCommand, <String>['dart', 'analyze', '--fatal-infos']);
  });

  test('a pure Dart package without example is analyzed alone and whole with dart', () {
    // Act
    final steps = stepsOf('core');

    // Assert
    expect(steps, hasLength(1));
    expect(steps.single.fetchCommands, <List<String>>[
      <String>['dart', 'pub', 'get'],
    ]);
    expect(steps.single.analyzeCommand, <String>['dart', 'analyze', '--fatal-infos', '.']);
  });

  test('every project of the repository that turns on an analyzer plugin is analyzed whole', () {
    // Arrange
    final repository = Repository.locate();
    final workspace = Workspace.load(repository: repository);
    final files = repository.files().toSet();
    final partial = <String>[];

    // Act
    for (final package in workspace.packages) {
      final entry = MatrixEntry.of(
        affected: AffectedPackage(package: package, reason: AffectedReason.fullRun),
        files: files,
      );
      for (final step in AnalysisStep.of(entry)) {
        final options = File(repository.absolute('${step.directory}/analysis_options.yaml'));
        if (!options.existsSync()) continue;
        final content = options.readAsStringSync();
        final plugins = content.contains('plugins:') || content.contains('/lints.yaml');
        final whole = step.paths.isEmpty || (step.paths.length == 1 && step.paths.single == '.');
        if (plugins && !whole) partial.add(step.directory);
      }
    }

    // Assert
    expect(partial, isEmpty);
  });

  test('an example that shows diagnostics may warn but must report each code', () {
    // Arrange
    const step = AnalysisStep(
      directory: 'fiber/app/lints/example',
      kind: PackageKind.flutter,
      expectedDiagnostics: <String>['stale_provider_read', 'unguarded_notify'],
    );
    const report = 'warning - lib/stale_provider_read.dart:43:19 - The read is stale. - stale_provider_read\n';

    // Act
    final missing = step.missingDiagnostics(report);

    // Assert
    expect(step.analyzeCommand, <String>['dart', 'analyze', '--no-fatal-warnings']);
    expect(missing, <String>['unguarded_notify']);
  });

  test('the example of fiber_app_lints is analyzed as a showcase', () {
    // Arrange
    final package = Package(
      pubspec: Pubspec.parse(directory: 'fiber/app/lints', source: 'name: fiber_app_lints\n'),
      example: Pubspec.parse(
        directory: 'fiber/app/lints/example',
        source: 'name: app_lints_example\ndependencies:\n  flutter:\n    sdk: flutter\n',
      ),
    );
    final entry = MatrixEntry.of(
      affected: AffectedPackage(package: package, reason: AffectedReason.fullRun),
      files: const <String>{'fiber/app/lints/lib/lints.dart', 'fiber/app/lints/example/lib/main.dart'},
    );

    // Act
    final steps = AnalysisStep.of(entry);

    // Assert
    expect(steps.last.directory, 'fiber/app/lints/example');
    expect(steps.last.expectedDiagnostics, packageOverrides['fiber_app_lints']!.expectedExampleDiagnostics);
  });

  test('the projects nested in an example are fetched before it is analyzed', () {
    // Arrange
    final package = Package(
      pubspec: Pubspec.parse(directory: 'fiber/app', source: 'name: fiber_app\n'),
      example: Pubspec.parse(
        directory: 'fiber/app/example',
        source: 'name: fiber_app_example\ndependencies:\n  flutter:\n    sdk: flutter\n',
      ),
    );
    final entry = MatrixEntry.of(
      affected: AffectedPackage(package: package, reason: AffectedReason.fullRun),
      files: const <String>{
        'fiber/app/lib/fiber_app.dart',
        'fiber/app/example/pubspec.yaml',
        'fiber/app/example/lib/main.dart',
        'fiber/app/example/strings/pubspec.yaml',
        'fiber/app/example/assets/pubspec.yaml',
        'fiber/app/example/assets/lib/main.dart',
      },
    );

    // Act
    final steps = AnalysisStep.of(entry);

    // Assert
    expect(steps.first.fetchCommands, <List<String>>[
      <String>['dart', 'pub', 'get'],
    ]);
    expect(steps.last.projects, <String>['assets', 'strings']);
    expect(steps.last.fetchCommands, <List<String>>[
      <String>['flutter', 'pub', 'get'],
      <String>['flutter', 'pub', 'get', '--directory', 'assets'],
      <String>['flutter', 'pub', 'get', '--directory', 'strings'],
    ]);
    expect(entry.toJson()['example_projects'], 'assets strings');
  });

  test('every project nested in an analyzed folder of the repository is fetched first', () {
    // Arrange
    final repository = Repository.locate();
    final workspace = Workspace.load(repository: repository);
    final files = repository.files().toSet();
    final pubspecs = <String>[
      for (final file in files)
        if (file.endsWith('/pubspec.yaml') && !file.startsWith('tool/ci/')) file.substring(0, file.lastIndexOf('/')),
    ];
    final unfetched = <String>[];

    // Act
    for (final package in workspace.packages) {
      final entry = MatrixEntry.of(
        affected: AffectedPackage(package: package, reason: AffectedReason.fullRun),
        files: files,
      );
      for (final step in AnalysisStep.of(entry)) {
        final folders = step.paths.isEmpty
            ? <String>[step.directory]
            : <String>[for (final path in step.paths) '${step.directory}/$path'];
        for (final project in pubspecs) {
          final isReached = project != step.directory && folders.any((folder) => project.startsWith('$folder/'));
          if (isReached && !step.projects.any((nested) => '${step.directory}/$nested' == project)) {
            unfetched.add('${step.directory}: $project');
          }
        }
      }
    }

    // Assert
    expect(unfetched, isEmpty);
    final fiberApp = AnalysisStep.of(
      MatrixEntry.of(
        affected: AffectedPackage(package: workspace.named('fiber_app')!, reason: AffectedReason.fullRun),
        files: files,
      ),
    );
    expect(fiberApp.last.projects, <String>['assets', 'lints', 'navigator', 'strings']);
  });
}
