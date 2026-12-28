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

import 'package:caleb_ci/src/analysis/analysis_step.dart';
import 'package:caleb_ci/src/analysis/example_diagnostics.dart';
import 'package:caleb_ci/src/analysis/package_kind.dart';
import 'package:caleb_ci/src/analysis/plugin_options.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/sample_workspace.dart';

void main() {
  List<AnalysisStep> stepsOf(String name) {
    final package = sampleWorkspace().named(name)!;
    return AnalysisStep.of(package: package, files: sampleFiles.keys.toSet());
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
      final isPlugin = isPluginTurnedOn(repository: repository, directory: package.path);
      for (final step in AnalysisStep.of(package: package, files: files, isPluginTurnedOn: isPlugin)) {
        final whole = step.paths.isEmpty || (step.paths.length == 1 && step.paths.single == '.');
        if (isPluginTurnedOn(repository: repository, directory: step.directory) && !whole) {
          partial.add(step.directory);
        }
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
    const files = <String>{'fiber/app/lints/lib/lints.dart', 'fiber/app/lints/example/lib/main.dart'};

    // Act
    final steps = AnalysisStep.of(package: package, files: files);

    // Assert
    expect(steps.last.directory, 'fiber/app/lints/example');
    expect(steps.last.expectedDiagnostics, expectedExampleDiagnostics['fiber_app_lints']);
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
    const files = <String>{
      'fiber/app/lib/fiber_app.dart',
      'fiber/app/example/pubspec.yaml',
      'fiber/app/example/lib/main.dart',
      'fiber/app/example/strings/pubspec.yaml',
      'fiber/app/example/strings/lib/main.dart',
      'fiber/app/example/assets/pubspec.yaml',
      'fiber/app/example/assets/lib/main.dart',
    };

    // Act
    final steps = AnalysisStep.of(package: package, files: files);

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
  });

  test('a package that turns on a plugin is analyzed whole, its nested projects fetched first', () {
    // Arrange
    final package = Package(
      pubspec: Pubspec.parse(directory: 'fiber/app', source: 'name: fiber_app\n'),
      example: Pubspec.parse(directory: 'fiber/app/example', source: 'name: fiber_app_example\n'),
    );
    const files = <String>{
      'fiber/app/lib/fiber_app.dart',
      'fiber/app/test/fiber_app_test.dart',
      'fiber/app/example/pubspec.yaml',
      'fiber/app/example/lib/main.dart',
      'fiber/app/.corpus/lints/pubspec.yaml',
      'fiber/app/.corpus/lints/lib/counter_state.dart',
    };

    // Act
    final steps = AnalysisStep.of(package: package, files: files, isPluginTurnedOn: true);

    // Assert
    expect(steps.first.analyzeCommand, <String>['dart', 'analyze', '--fatal-infos', '.']);
    expect(steps.first.fetchCommands, <List<String>>[
      <String>['dart', 'pub', 'get'],
      <String>['dart', 'pub', 'get', '--directory', '.corpus/lints'],
      <String>['dart', 'pub', 'get', '--directory', 'example'],
    ]);
  });

  test('a package with a plugin leaves out the projects of another clone mounted inside it', () {
    // Arrange
    final package = Package(
      pubspec: Pubspec.parse(directory: 'fiber/app', source: 'name: fiber_app\n'),
    );
    const files = <String>{
      'fiber/app/lib/fiber_app.dart',
      'fiber/app/devtools/pubspec.yaml',
      'fiber/app/devtools/lib/main.dart',
      'fiber/app/lints/pubspec.yaml',
      'fiber/app/lints/lib/lints.dart',
    };

    // Act
    final steps = AnalysisStep.of(package: package, files: files, isPluginTurnedOn: true);

    // Assert
    expect(steps.single.paths, <String>['.']);
    expect(steps.single.projects, <String>['devtools']);
  });

  test('a package without a plugin keeps its Dart folders while it holds other projects', () {
    // Arrange
    final package = Package(
      pubspec: Pubspec.parse(directory: 'fiber/app', source: 'name: fiber_app\n'),
      example: Pubspec.parse(directory: 'fiber/app/example', source: 'name: fiber_app_example\n'),
    );
    const files = <String>{
      'fiber/app/lib/fiber_app.dart',
      'fiber/app/example/pubspec.yaml',
      'fiber/app/example/lib/main.dart',
    };

    // Act
    final steps = AnalysisStep.of(package: package, files: files);

    // Assert
    expect(steps.first.paths, <String>['lib']);
    expect(steps.first.projects, isEmpty);
  });

  test('a project nested without a Dart file is neither fetched nor keeps its package from being analyzed whole', () {
    // Arrange
    final package = Package(
      pubspec: Pubspec.parse(directory: 'fiber/services/lints', source: 'name: fiber_services_lints\n'),
    );
    const files = <String>{
      'fiber/services/lints/lib/lints.dart',
      'fiber/services/lints/test/convergence/convergence_test.dart',
      'fiber/services/lints/test/convergence/package/pubspec.yaml',
    };

    // Act
    final steps = AnalysisStep.of(package: package, files: files);

    // Assert
    expect(steps.single.paths, <String>['.']);
    expect(steps.single.projects, isEmpty);
  });

  test('every project nested in an analyzed folder of the repository is fetched first', () {
    // Arrange
    final repository = Repository.locate();
    final workspace = Workspace.load(repository: repository);
    final files = repository.files().toSet();
    final pubspecs = <String>[
      for (final file in files)
        if (file.endsWith('/pubspec.yaml') && !file.startsWith('tool/ci/')) file.substring(0, file.lastIndexOf('/')),
    ].where((project) => files.any((file) => file.startsWith('$project/') && file.endsWith('.dart'))).toList();
    final unfetched = <String>[];

    // Act
    for (final package in workspace.packages) {
      final isPlugin = isPluginTurnedOn(repository: repository, directory: package.path);
      for (final step in AnalysisStep.of(package: package, files: files, isPluginTurnedOn: isPlugin)) {
        final folders = step.paths.isEmpty
            ? <String>[step.directory]
            : <String>[
                for (final path in step.paths)
                  if (path == '.') step.directory else '${step.directory}/$path',
              ];
        for (final project in pubspecs) {
          final isOtherClone = Repository.packageClones.keys.any(
            (mount) => mount.startsWith('${step.directory}/') && '$project/'.startsWith('$mount/'),
          );
          final isReached =
              project != step.directory && !isOtherClone && folders.any((folder) => project.startsWith('$folder/'));
          if (isReached && !step.projects.any((nested) => '${step.directory}/$nested' == project)) {
            unfetched.add('${step.directory}: $project');
          }
        }
      }
    }

    // Assert
    expect(unfetched, isEmpty);
    final fiberApp = AnalysisStep.of(package: workspace.named('fiber_app')!, files: files, isPluginTurnedOn: true);
    expect(fiberApp.first.paths, <String>['.']);
    expect(fiberApp.first.projects, allOf(contains('.corpus/lints'), isNot(contains('lints'))));
    expect(fiberApp.last.projects, <String>['assets', 'navigator', 'strings']);
  });
}
