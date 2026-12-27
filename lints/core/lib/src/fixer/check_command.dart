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

import 'package:fiber_lint/src/error/common_lints_exception.dart';
import 'package:fiber_lint/src/fixer/finding.dart';
import 'package:fiber_lint/src/fixer/findings_text.dart';
import 'package:fiber_lint/src/fixer/lint_checker.dart';
import 'package:fiber_lint/src/lint.dart';

/// The exit code of the check and the fix when the files hold no finding.
const int noFindingExitCode = 0;

/// The exit code of the check and the fix when the files hold findings.
const int findingsExitCode = 1;

/// The exit code of the check and the fix when they could not run to the
/// end: a target missing or out of the package, `dart analyze` failing or
/// never giving the same diagnostics twice, the analyzer plugins not
/// starting, a pass of the fix undone.
const int failureExitCode = 2;

/// Runs the check command of a plugin in the current package, changing
/// nothing, and returns its exit code: [noFindingExitCode],
/// [findingsExitCode] or [failureExitCode].
///
/// [arguments] are the files and folders to check, relative to the
/// package, and the options: none checks the whole package. The package is
/// [directory], the current directory when it is `null`. Each umbrella
/// package has a `check` executable that calls it with its rules:
///
/// ```dart
/// Future<void> main(List<String> arguments) async {
///   exitCode = await runCheckCommand(
///     arguments: arguments,
///     lints: <Lint>[...commonLints, ...appLints],
///   );
/// }
/// ```
///
/// A finding is an error, a warning, any diagnostic of the rules of
/// [lints], and with `--fatal-infos` any info too. `--format=json` prints
/// them as one JSON object for a tool to read.
Future<int> runCheckCommand({required List<String> arguments, required List<Lint> lints, Directory? directory}) async {
  if (arguments.contains('-h') || arguments.contains('--help')) {
    stdout.writeln(_usage);
    return noFindingExitCode;
  }
  final options = <String>[
    for (final argument in arguments)
      if (argument.startsWith('-')) argument,
  ];
  final unknown = options.where((option) => !_options.contains(option)).toList();
  if (unknown.isNotEmpty) {
    stderr
      ..writeln('Unknown option: ${unknown.join(', ')}.')
      ..writeln(_usage);
    return failureExitCode;
  }
  final package = directory ?? Directory.current;
  final targets = <String>[
    for (final argument in arguments)
      if (!argument.startsWith('-')) argument,
  ];
  final List<Finding> findings;
  try {
    findings = await LintChecker(
      directory: package,
      lints: lints,
      isInfoFatal: options.contains(_fatalInfos),
    ).check(targets);
  } on CommonLintsException catch (failure) {
    stderr.writeln(failure.message);
    return failureExitCode;
  }
  if (options.contains(_json)) {
    stdout.writeln(
      jsonEncode(<String, Object>{
        'findings': <Map<String, Object>>[for (final finding in findings) finding.toJson()],
      }),
    );
  } else {
    stdout.writeln(findingsText(findings: findings, directory: package));
  }
  return findings.isEmpty ? noFindingExitCode : findingsExitCode;
}

const String _fatalInfos = '--fatal-infos';

const String _json = '--format=json';

const List<String> _options = <String>[_fatalInfos, _json, '--format=text'];

const String _usage = '''
Checks the package against the Fiber lint rules, without changing anything.

Usage: check [<file or folder> ...] [--fatal-infos] [--format=text|json]

With no file or folder, the whole package is checked, with the packages it
holds, as its example/.

  --fatal-infos     Report the infos of the other rules too.
  --format=json     Print the findings as one JSON object.

Exit code: 0 when there is no finding, 1 when there are findings, 2 when the
check could not run to the end, as when the analyzer plugins did not start.''';
