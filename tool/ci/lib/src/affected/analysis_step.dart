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

import 'package:caleb_ci/src/affected/matrix.dart';

/// One run of the analyzer that a package job of the CI makes: on the
/// package itself, or on its example and the projects nested in it.
///
/// `bin/analyze_packages.dart` runs the same steps on the computer, so a
/// package or an example that no longer compiles fails before the pull
/// request.
///
/// ```dart
/// for (final step in AnalysisStep.of(entry)) {
///   step.fetchCommands.forEach(print);
///   print('${step.directory}: ${step.analyzeCommand.join(' ')}');
/// }
/// ```
final class AnalysisStep {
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

  /// The analyses of the package of [entry], then of its example, as the
  /// workflow makes them.
  ///
  /// A package with no Dart folder of its own is not analyzed itself, and
  /// its example is analyzed when it has one.
  static List<AnalysisStep> of(MatrixEntry entry) {
    final exampleKind = entry.exampleKind;
    return <AnalysisStep>[
      if (entry.analyzePaths.isNotEmpty)
        AnalysisStep(directory: entry.path, kind: entry.kind, paths: entry.analyzePaths),
      if (exampleKind != null)
        AnalysisStep(
          directory: '${entry.path}/example',
          kind: exampleKind,
          expectedDiagnostics: entry.override.expectedExampleDiagnostics,
          projects: entry.exampleProjects,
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
}
