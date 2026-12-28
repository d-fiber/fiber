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

import 'package:caleb_ci/src/analysis/example_diagnostics.dart';
import 'package:caleb_ci/src/analysis/package_kind.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:path/path.dart' as p;

/// One run of the analyzer on a package of Fiber: on the package itself, or
/// on its example and the projects nested in it.
///
/// `bin/analyze_packages.dart` runs these steps on the computer, so a
/// package or an example that no longer compiles fails before the pull
/// request.
///
/// ```dart
/// for (final step in AnalysisStep.of(package: package, files: files)) {
///   step.fetchCommands.forEach(print);
///   print('${step.directory}: ${step.analyzeCommand.join(' ')}');
/// }
/// ```
final class AnalysisStep {
  static const List<String> _dartFolders = <String>['lib', 'test', 'bin', 'tool', 'integration_test'];

  /// The folder the commands run in, relative to the repository root.
  final String directory;

  /// The SDK of the project in [directory].
  final PackageKind kind;

  /// The folders the analyzer checks, relative to [directory], or empty for
  /// the whole folder.
  final List<String> paths;

  /// The diagnostic codes the analysis must report, for an example that
  /// shows diagnostics on purpose, or empty when it must report nothing.
  final List<String> expectedDiagnostics;

  /// The projects nested in [directory], relative to it, whose files the
  /// analysis reaches too.
  final List<String> projects;

  /// The analysis of [paths] in [directory], a project of [kind].
  const AnalysisStep({
    required this.directory,
    required this.kind,
    this.paths = const <String>[],
    this.expectedDiagnostics = const <String>[],
    this.projects = const <String>[],
  });

  /// The analyses of [package], then of its example, whose files are
  /// [files] (every file of the repository).
  ///
  /// A package with no Dart folder of its own is not analyzed itself, and
  /// its example is analyzed when it has one. A package is analyzed whole,
  /// `.`, when no other project is nested in it, or when its analysis options
  /// turn on an analyzer plugin, [isPluginTurnedOn]: `dart analyze` given a
  /// folder below the root of a package reports none of the rules of the
  /// plugins. A package with a plugin that holds other projects, such as
  /// `fiber_app` with its example and `.corpus/lints`, fetches them first,
  /// so that the analysis resolves them. Without a plugin, it keeps its Dart
  /// folders, and its example is analyzed on its own.
  static List<AnalysisStep> of({required Package package, required Set<String> files, bool isPluginTurnedOn = false}) {
    final example = package.example;
    final folders = <String>[
      for (final folder in _dartFolders)
        if (files.any((file) => file.startsWith('${package.path}/$folder/') && file.endsWith('.dart'))) folder,
    ];
    final nested = _projectsIn(files: files, folder: package.path);
    final isWhole = nested.isEmpty || isPluginTurnedOn;
    final paths = folders.isEmpty || !isWhole ? folders : const <String>['.'];
    return <AnalysisStep>[
      if (paths.isNotEmpty)
        AnalysisStep(
          directory: package.path,
          kind: PackageKind.of(package.pubspec),
          paths: paths,
          projects: isPluginTurnedOn ? nested : const <String>[],
        ),
      if (example != null)
        AnalysisStep(
          directory: example.directory,
          kind: PackageKind.of(example),
          expectedDiagnostics: expectedExampleDiagnostics[package.name] ?? const <String>[],
          projects: _projectsIn(files: files, folder: example.directory),
        ),
    ];
  }

  /// The commands that fetch the dependencies of the project, then of each
  /// of its [projects].
  ///
  /// Without them, a nested project does not resolve the imports of its own
  /// package, and the analysis of [directory] fails on a fresh checkout.
  List<List<String>> get fetchCommands => <List<String>>[
    <String>[kind.value, 'pub', 'get'],
    for (final project in projects) <String>[kind.value, 'pub', 'get', '--directory', project],
  ];

  /// The command that analyzes the project.
  ///
  /// It is `dart analyze` for a Flutter project too: `flutter analyze` stops
  /// as soon as the analysis server is done with its own diagnostics, before
  /// the analyzer plugins report theirs, so it would let every rule of
  /// `fiber_app_lints` and `fiber_services_lints` through.
  ///
  /// An example that shows diagnostics on purpose may report warnings and
  /// infos, but no error.
  List<String> get analyzeCommand => expectedDiagnostics.isEmpty
      ? <String>['dart', 'analyze', '--fatal-infos', ...paths]
      : const <String>['dart', 'analyze', '--no-fatal-warnings'];

  /// The codes of [expectedDiagnostics] that [report], the output of
  /// [analyzeCommand], does not hold.
  List<String> missingDiagnostics(String report) => <String>[
    for (final code in expectedDiagnostics)
      if (!RegExp('- ${RegExp.escape(code)}\$', multiLine: true).hasMatch(report)) code,
  ];

  /// The folders below [folder] that hold a `pubspec.yaml` and a Dart file
  /// of their own, relative to [folder], sorted.
  ///
  /// A project without a Dart file, such as a fixture whose code a test
  /// writes into it, resolves nothing and gives the analysis nothing to
  /// read, so it needs no fetch and leaves its package analyzed whole. A
  /// project of another clone mounted below [folder], such as
  /// `fiber_app_lints` at `fiber/app/lints`, is not on disk in [folder]: the
  /// analysis of [folder] never reaches it, and it is analyzed on its own.
  static List<String> _projectsIn({required Set<String> files, required String folder}) {
    final prefix = '$folder/';
    final otherClones = <String>[
      for (final mount in Repository.packageClones.keys)
        if (mount.startsWith(prefix)) mount,
    ];
    return <String>[
      for (final file in files)
        if (file.startsWith(prefix) && p.posix.basename(file) == 'pubspec.yaml' && p.posix.dirname(file) != folder)
          if (files.any((dart) => dart.startsWith('${p.posix.dirname(file)}/') && dart.endsWith('.dart')))
            if (!otherClones.any((mount) => file.startsWith('$mount/'))) p.posix.dirname(file).substring(prefix.length),
    ]..sort();
  }
}
