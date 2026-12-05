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

import 'package:caleb_ci/src/checks/record_check.dart';
import 'package:test/test.dart';

void main() {
  const check = RecordCheck();

  List<String> kinds(String source) => check
      .check(path: 'lib/a.dart', source: source)
      .map((finding) => finding.message.split(':').first)
      .toList();

  test('a record type, literal and pattern are found', () {
    // Arrange
    const source =
        '(int, String) pair() => (1, "a");\n'
        'void use() { final (a, b) = pair(); }\n';

    // Act
    final found = kinds(source);

    // Assert
    expect(found, <String>['record type', 'record literal', 'record pattern']);
  });

  test('.indexed is found', () {
    // Arrange
    const source = 'void use(List<int> list) { list.indexed; }\n';

    // Act
    final found = kinds(source);

    // Assert
    expect(found, <String>['.indexed']);
  });

  test('a parenthesized expression and a record in a string pass', () {
    // Arrange
    const source = 'int a = (1 + 2) * 3;\nconst s = "(a, b)";\n';

    // Act
    final found = kinds(source);

    // Assert
    expect(found, isEmpty);
  });

  test('a finding gives the line of the record', () {
    // Arrange
    const source = 'void a() {}\n\nvar b = (1, 2);\n';

    // Act
    final findings = check.check(path: 'lib/a.dart', source: source);

    // Assert
    expect(findings.single.line, 3);
  });

  test('generated files are skipped', () {
    // Arrange
    const source = 'var b = (1, 2);\n';

    // Act
    final findings = check.check(path: 'lib/a.g.dart', source: source);

    // Assert
    expect(findings, isEmpty);
  });
}
