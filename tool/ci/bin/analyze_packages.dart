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

import 'package:args/args.dart';
import 'package:caleb_ci/src/affected/affected_packages.dart';
import 'package:caleb_ci/src/affected/analysis_step.dart';
import 'package:caleb_ci/src/affected/matrix.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// Analyzes every package of the repository and its example, as the package
/// jobs of the CI do: the examples of `fiber_app`, its DevTools app and the
/// example of its lints included.
///
/// Each project fetches its dependencies, those of the projects nested in
/// it included, such as the small apps of the example of `fiber_app`, with
/// `flutter pub get` or `dart pub get`, then runs `dart analyze` with
/// `--fatal-infos` on the whole package when no other project is nested in
/// it, which reports the rules of the analyzer plugins that `flutter analyze`
/// and the analysis of a sub-folder miss. So it passes on a fresh checkout, with no
/// command to run by hand first. The example of a package that shows
/// diagnostics on purpose may report warnings and infos, but no error, and
/// must report every code its package expects. `--package` keeps only the
/// packages named.
///
/// Exits with 1 when one analysis fails, after running every one.
///
/// ```sh
/// dart run bin/analyze_packages.dart
/// dart run bin/analyze_packages.dart --package fiber_app_lints --package navigator_example
/// ```
void main(List<String> arguments) {
  final parser = ArgParser()
    ..addMultiOption('package', help: 'Analyze only the package of this name.')
    ..addFlag('help', abbr: 'h', negatable: false);
  final options = parser.parse(arguments);
  if (options.flag('help')) {
    stdout.writeln(parser.usage);
    return;
  }
  final names = options.multiOption('package');
  final repository = Repository.locate();
  final workspace = Workspace.load(repository: repository);
  final unknown = names.where((name) => workspace.named(name) == null).toList();
  if (unknown.isNotEmpty) {
    stderr.writeln('No package named ${unknown.join(', ')}.');
    exitCode = 64;
    return;
  }
  final files = repository.files().toSet();
  final failures = <String>[];
  for (final package in workspace.packages) {
    if (names.isNotEmpty && !names.contains(package.name)) continue;
    final entry = MatrixEntry.of(
      affected: AffectedPackage(package: package, reason: AffectedReason.fullRun),
      files: files,
    );
    for (final step in AnalysisStep.of(entry)) {
      final failure = _analyze(step: step, repository: repository);
      if (failure != null) failures.add(failure);
    }
  }
  stdout.writeln();
  if (failures.isEmpty) {
    stdout.writeln('Every package and example is analyzed without issue.');
    return;
  }
  stdout.writeln('Failed analyses:');
  failures.forEach(stdout.writeln);
  exitCode = 1;
}

String? _analyze({required AnalysisStep step, required Repository repository}) {
  stdout.writeln('${step.directory}: ${step.analyzeCommand.join(' ')}');
  final directory = repository.absolute(step.directory);
  for (final command in step.fetchCommands) {
    final fetch = _run(command, directory: directory);
    if (fetch.exitCode != 0) {
      stdout.writeln(_output(fetch));
      return '  ${step.directory}: ${command.join(' ')} failed';
    }
  }
  final analysis = _run(step.analyzeCommand, directory: directory);
  final report = _output(analysis);
  if (analysis.exitCode != 0) {
    stdout.writeln(report);
    return '  ${step.directory}: ${step.analyzeCommand.join(' ')} failed';
  }
  final missing = step.missingDiagnostics(report);
  if (missing.isNotEmpty) {
    stdout.writeln(report);
    return '  ${step.directory}: no longer reports ${missing.join(', ')}';
  }
  return null;
}

ProcessResult _run(List<String> command, {required String directory}) => Process.runSync(
  command.first,
  command.skip(1).toList(),
  workingDirectory: directory,
  runInShell: Platform.isWindows,
);

String _output(ProcessResult result) => '${result.stdout}${result.stderr}'.trimRight();
