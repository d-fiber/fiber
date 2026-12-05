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

import 'package:caleb_ci/src/affected/affected_packages.dart';
import 'package:caleb_ci/src/affected/matrix.dart';

/// The matrices and the summary that the `affected` job hands to the others.
///
/// ```dart
/// final report = AffectedReport.of(affected, files);
/// report.matrixJson; // {"include":[{"name":"fiber_observable",...}]}
/// ```
final class AffectedReport {
  /// The packages to test and why.
  final AffectedPackages affected;

  /// One job per package.
  final List<MatrixEntry> entries;

  /// One job per plugin and platform.
  final List<NativeEntry> nativeEntries;

  /// A report of [affected] with its [entries] and [nativeEntries].
  const AffectedReport({
    required this.affected,
    required this.entries,
    required this.nativeEntries,
  });

  /// The report of [affected], whose files are [files] (every file of the
  /// repository).
  factory AffectedReport.of({
    required AffectedPackages affected,
    required Set<String> files,
  }) => AffectedReport(
    affected: affected,
    entries: <MatrixEntry>[
      for (final item in affected.packages)
        MatrixEntry.of(affected: item, files: files),
    ],
    nativeEntries: NativeEntry.of(affected: affected.packages, files: files),
  );

  /// The package matrix, as `strategy.matrix` reads it with `fromJSON`.
  String get matrixJson => jsonEncode(<String, Object>{
    'include': <Map<String, Object>>[
      for (final entry in entries) entry.toJson(),
    ],
  });

  /// The native matrix, as `strategy.matrix` reads it with `fromJSON`.
  String get nativeMatrixJson => jsonEncode(<String, Object>{
    'include': <Map<String, Object>>[
      for (final entry in nativeEntries) entry.toJson(),
    ],
  });

  /// The summary of the run in Markdown, shown on the page of the job.
  String get markdown {
    final buffer = StringBuffer()
      ..writeln('## Affected packages')
      ..writeln();
    final cause = affected.fullRunCause;
    if (cause != null) {
      buffer
        ..writeln('Full run: $cause.')
        ..writeln();
    } else {
      buffer
        ..writeln(
          '${affected.changedFiles.length} changed files, '
          '${entries.length} packages to test.',
        )
        ..writeln();
    }
    if (entries.isEmpty) {
      buffer.writeln('No package to test.');
      return buffer.toString();
    }
    buffer
      ..writeln(
        '| Package | Path | Reason | SDK | Tests | Example | Generator |',
      )
      ..writeln('| --- | --- | --- | --- | --- | --- | --- |');
    for (final entry in entries) {
      final example = entry.exampleKind == null
          ? 'none'
          : '${entry.exampleKind!.value}, tests ${entry.exampleTestRunner.value}';
      buffer.writeln(
        '| `${entry.name}` | `${entry.path}` | ${entry.reason} '
        '| ${entry.kind.value} | ${entry.testRunner.value} | $example '
        '| ${entry.codeGeneration.generator.value} |',
      );
    }
    buffer.writeln();
    if (nativeEntries.isEmpty) {
      buffer.writeln('No native build.');
    } else {
      final builds = nativeEntries
          .map((entry) => '`${entry.package.name}` on ${entry.platform.id}')
          .join(', ');
      buffer.writeln('Native builds: $builds.');
    }
    return buffer.toString();
  }
}
