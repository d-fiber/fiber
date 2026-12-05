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

import 'package:args/args.dart';
import 'package:caleb_ci/src/affected/affected_packages.dart';
import 'package:caleb_ci/src/affected/affected_report.dart';
import 'package:caleb_ci/src/github.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// Prints the packages a change touches, and the GitHub Actions matrices to
/// test them.
///
/// The changed files come from `git diff` between `--base` and `--head`, or
/// from `--files`. `--all` tests every package. In GitHub Actions, the
/// matrices become the outputs `matrix`, `native_matrix`, `has_packages`,
/// `has_native` and `full_run` of the step, and the table of packages goes
/// to the summary of the job.
///
/// ```sh
/// dart run bin/affected.dart --files packages/core/observable/lib/observable.dart
/// dart run bin/affected.dart --base origin/main --head HEAD --merge-base
/// dart run bin/affected.dart --all --cause "weekly run"
/// ```
void main(List<String> arguments) {
  final parser = ArgParser()
    ..addFlag('all', negatable: false, help: 'Test every package.')
    ..addOption('cause', defaultsTo: 'asked by hand', help: 'Why --all.')
    ..addOption('base', help: 'The commit the diff starts from.')
    ..addOption('head', defaultsTo: 'HEAD', help: 'The commit it ends at.')
    ..addFlag(
      'merge-base',
      negatable: false,
      help: 'Start the diff at the commit --base and --head share.',
    )
    ..addMultiOption('files', help: 'The changed files, instead of git.')
    ..addFlag('json', negatable: false, help: 'Print only the matrix.')
    ..addFlag('help', abbr: 'h', negatable: false);
  final options = parser.parse(arguments);
  if (options.flag('help')) {
    stdout.writeln(parser.usage);
    return;
  }
  final repository = Repository.locate();
  final workspace = Workspace.load(repository: repository);
  final detector = AffectedDetector(workspace);
  final github = GitHubActions();
  final affected = _detect(
    options: options,
    repository: repository,
    detector: detector,
  );
  final report = AffectedReport.of(
    affected: affected,
    files: repository.files().toSet(),
  );

  github
    ..setOutput(name: 'matrix', value: report.matrixJson)
    ..setOutput(name: 'native_matrix', value: report.nativeMatrixJson)
    ..setOutput(name: 'has_packages', value: '${report.entries.isNotEmpty}')
    ..setOutput(name: 'has_native', value: '${report.nativeEntries.isNotEmpty}')
    ..setOutput(name: 'full_run', value: '${affected.isFullRun}')
    ..appendSummary(report.markdown);

  if (options.flag('json')) {
    stdout.writeln(report.matrixJson);
    return;
  }
  const encoder = JsonEncoder.withIndent('  ');
  stdout
    ..writeln(report.markdown)
    ..writeln('Package matrix:')
    ..writeln(encoder.convert(jsonDecode(report.matrixJson)))
    ..writeln('Native matrix:')
    ..writeln(encoder.convert(jsonDecode(report.nativeMatrixJson)));
}

AffectedPackages _detect({
  required ArgResults options,
  required Repository repository,
  required AffectedDetector detector,
}) {
  if (options.flag('all')) return detector.all(cause: options.option('cause')!);
  final files = options.multiOption('files');
  if (files.isNotEmpty) return detector.detect(files);
  final base = options.option('base');
  if (base == null || base.isEmpty) {
    return detector.all(cause: 'no base commit to compare with');
  }
  if (!repository.hasCommit(base)) {
    stdout.writeln(
      'The base commit $base is not in this clone (new branch or force '
      'push): every package is tested.',
    );
    return detector.all(cause: 'the base commit $base is unknown');
  }
  final head = options.option('head')!;
  final changed = repository.changedFiles(
    base: base,
    head: head,
    sinceMergeBase: options.flag('merge-base'),
  );
  return detector.detect(changed);
}
