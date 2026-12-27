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

import 'package:fiber_lint/fiber_lint.dart';
import 'package:fiber_lint/src/fixer/finding.dart';
import 'package:fiber_lint/src/fixer/findings_text.dart';
import 'package:fiber_lint/src/fixer/reported_diagnostic.dart';
import 'package:test/test.dart';

import '../../support/final_locals.dart';

const ReportedDiagnostic _error = ReportedDiagnostic(
  code: 'undefined_identifier',
  path: '/app/lib/b.dart',
  offset: 0,
  length: 1,
  line: 3,
  column: 2,
  severity: FindingSeverity.error,
  message: 'Undefined name.',
);

const ReportedDiagnostic _warning = ReportedDiagnostic(
  code: 'no_open_word',
  path: '/app/lib/a.dart',
  offset: 0,
  length: 1,
  line: 7,
  column: 3,
  severity: FindingSeverity.warning,
  message: "'open' is named with 'open'.",
);

const ReportedDiagnostic _info = ReportedDiagnostic(
  code: 'prefer_final_locals',
  path: '/app/lib/a.dart',
  offset: 0,
  length: 1,
  line: 2,
  column: 5,
  message: 'This local is never assigned again.',
);

void main() {
  test('the errors and the warnings are findings, sorted by file and line', () {
    // Act
    final findings = Finding.among(diagnostics: <ReportedDiagnostic>[_error, _info, _warning], lints: const <Lint>[]);

    // Assert
    expect(<String>[for (final finding in findings) finding.code], <String>['no_open_word', 'undefined_identifier']);
  });

  test('the infos are findings with isInfoFatal', () {
    // Act
    final findings = Finding.among(
      diagnostics: <ReportedDiagnostic>[_warning, _info],
      lints: const <Lint>[],
      isInfoFatal: true,
    );

    // Assert
    expect(<String>[for (final finding in findings) finding.code], <String>['prefer_final_locals', 'no_open_word']);
  });

  test('an info of a rule of the plugin is a finding', () {
    // Act
    final findings = Finding.among(
      diagnostics: <ReportedDiagnostic>[_info],
      lints: <Lint>[Lint(rule: FinalLocals())],
    );

    // Assert
    expect(findings.single.code, 'prefer_final_locals');
  });

  test('a finding is written as JSON', () {
    // Arrange
    final finding = Finding.among(diagnostics: <ReportedDiagnostic>[_warning], lints: const <Lint>[]).single;

    // Act
    final json = finding.toJson();

    // Assert
    expect(json, <String, Object>{
      'path': '/app/lib/a.dart',
      'line': 7,
      'column': 3,
      'severity': 'warning',
      'code': 'no_open_word',
      'message': "'open' is named with 'open'.",
    });
  });

  test('the severities of dart analyze are read, an unknown one as an info', () {
    // Act
    final severities = <FindingSeverity>[
      for (final name in <Object?>['ERROR', 'WARNING', 'INFO', null]) FindingSeverity.named(name),
    ];

    // Assert
    expect(severities, <FindingSeverity>[
      FindingSeverity.error,
      FindingSeverity.warning,
      FindingSeverity.info,
      FindingSeverity.info,
    ]);
  });

  test('the findings are printed one per line, then counted', () {
    // Arrange
    final findings = Finding.among(diagnostics: <ReportedDiagnostic>[_error, _warning], lints: const <Lint>[]);

    // Act
    final text = findingsText(findings: findings, directory: Directory('/app'));

    // Assert
    expect(text, '''
lib/a.dart:7:3  warning  no_open_word  'open' is named with 'open'.
lib/b.dart:3:2  error  undefined_identifier  Undefined name.
2 findings in 2 files.''');
  });

  test('no finding is said in words', () {
    // Act
    final text = findingsText(findings: const <Finding>[], directory: Directory('/app'));

    // Assert
    expect(text, 'No findings.');
  });
}
