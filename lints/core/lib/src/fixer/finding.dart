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

import 'package:fiber_lint/src/fixer/reported_diagnostic.dart';
import 'package:fiber_lint/src/lint.dart';
import 'package:meta/meta.dart';

/// How serious a [Finding] is, as `dart analyze` tells it.
enum FindingSeverity {
  /// A compile error.
  error,

  /// A warning, as the rules of fiber_lint.
  warning,

  /// A hint of style, as most rules of the linter.
  info;

  /// The severity `dart analyze --format=json` names [name], as `WARNING`;
  /// [info] for any other name.
  static FindingSeverity named(Object? name) => switch (name) {
    'ERROR' => error,
    'WARNING' => warning,
    _ => info,
  };
}

/// One diagnostic that the check reports, or that the fix could not fix:
/// the rule [code] at [line] and [column] of the file [path].
///
/// ```dart
/// for (final finding in await LintChecker(directory: directory, lints: lints).check()) {
///   print('${finding.path}:${finding.line}:${finding.column} ${finding.code}');
/// }
/// ```
final class Finding {
  /// The absolute path of the file.
  final String path;

  /// The line of the start of the diagnostic, from 1.
  final int line;

  /// The column of the start of the diagnostic, from 1.
  final int column;

  /// How serious it is.
  final FindingSeverity severity;

  /// The name of the rule, such as `no_open_word`.
  final String code;

  /// What the rule says, its correction after it when it has one.
  final String message;

  /// The finding of [code] at [line] and [column] of [path].
  const Finding({
    required this.path,
    required this.line,
    required this.column,
    required this.severity,
    required this.code,
    required this.message,
  });

  /// The findings among [diagnostics]: the errors, the warnings, the
  /// diagnostics of the rules of [lints] whatever their severity, and the
  /// infos too when [isInfoFatal].
  @internal
  static List<Finding> among({
    required List<ReportedDiagnostic> diagnostics,
    required List<Lint> lints,
    bool isInfoFatal = false,
  }) {
    final codes = <String>[for (final lint in lints) lint.rule.name];
    return <Finding>[
      for (final diagnostic in diagnostics)
        if (isInfoFatal || diagnostic.severity != FindingSeverity.info || codes.contains(diagnostic.code))
          Finding(
            path: diagnostic.path,
            line: diagnostic.line,
            column: diagnostic.column,
            severity: diagnostic.severity,
            code: diagnostic.code,
            message: diagnostic.message,
          ),
    ]..sort(_compare);
  }

  /// The finding as a JSON object, as `check --format=json` prints it.
  Map<String, Object> toJson() => <String, Object>{
    'path': path,
    'line': line,
    'column': column,
    'severity': severity.name,
    'code': code,
    'message': message,
  };

  static int _compare(Finding first, Finding second) {
    final byPath = first.path.compareTo(second.path);
    if (byPath != 0) return byPath;
    final byLine = first.line.compareTo(second.line);
    return byLine != 0 ? byLine : first.column.compareTo(second.column);
  }
}
