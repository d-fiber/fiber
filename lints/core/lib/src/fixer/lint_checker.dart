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
import 'package:fiber_lint/src/fixer/finding.dart';
import 'package:fiber_lint/src/fixer/package_targets.dart';
import 'package:fiber_lint/src/fixer/plugin_probe.dart';
import 'package:fiber_lint/src/fixer/reported_diagnostic.dart';
import 'package:fiber_lint/src/lint.dart';

/// Reads the findings of a whole package, or of some of its files, without
/// changing anything: what a CI gate checks.
///
/// The diagnostics come from `dart analyze`, run the way the fix runs it:
/// one context root at a time, each package the package holds, as its
/// `example/`, from its own folder, and again until two runs in a row
/// agree. So a finding the analysis server dropped on one run is not
/// missed, and the check gives the same findings on every run.
///
/// ```dart
/// final findings = await LintChecker(
///   directory: Directory.current,
///   lints: <Lint>[...commonLints, ...appLints],
/// ).check(<String>['lib']);
/// ```
final class LintChecker {
  /// The root of the package.
  final Directory directory;

  /// The rules whose diagnostics are findings whatever their severity.
  final List<Lint> lints;

  /// Whether the infos of the other rules are findings too.
  final bool isInfoFatal;

  /// A check of the package in [directory] for the rules of [lints].
  const LintChecker({required this.directory, required this.lints, this.isInfoFatal = false});

  /// The findings of the files and folders of [targets], relative to
  /// [directory], or of the whole package when [targets] is empty, sorted
  /// by file, line and column.
  ///
  /// Throws a `CommonLintsException` when a target does not exist or is
  /// out of the package, when `dart analyze` fails, when no two of its
  /// runs in a row agree, or when the analyzer plugins of a package do not
  /// run (see `PluginProbe`).
  Future<List<Finding>> check([List<String> targets = const <String>[]]) async {
    final roots = PackageTargets(directory).resolve(targets);
    final diagnostics = await AnalysisRun(directory).diagnostics();
    await PluginProbe.probeAll(root: directory, codes: <String>[for (final lint in lints) lint.rule.name]);
    return Finding.among(
      diagnostics: <ReportedDiagnostic>[
        for (final diagnostic in diagnostics)
          if (PackageTargets.isTarget(path: diagnostic.path, roots: roots)) diagnostic,
      ],
      lints: lints,
      isInfoFatal: isInfoFatal,
    );
  }
}
