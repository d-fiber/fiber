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

import 'package:caleb_ci/src/coverage/lcov.dart';
import 'package:test/test.dart';

void main() {
  const source =
      'SF:lib/a.dart\nDA:1,1\nDA:2,0\nLF:2\nLH:1\nend_of_record\n'
      'SF:lib/b.dart\nDA:1,3\nDA:2,1\nDA:3,0\nDA:4,1\nend_of_record\n'
      'SF:lib/gen/c.g.dart\nDA:1,0\nLF:1\nLH:0\nend_of_record\n';

  test('the totals add the files and leave the generated ones out', () {
    // Arrange
    final report = LcovReport.parse(source);

    // Act
    final percent = report.percent;

    // Assert
    expect(report.files.map((file) => file.path), <String>[
      'lib/a.dart',
      'lib/b.dart',
    ]);
    expect(report.found, 6);
    expect(report.hit, 4);
    expect(percent, closeTo(66.7, 0.1));
  });

  test('the lines are counted from DA when LF and LH are missing', () {
    // Arrange
    final report = LcovReport.parse(source);

    // Act
    final b = report.files.last;

    // Assert
    expect(b.found, 4);
    expect(b.hit, 3);
  });

  test('the summary starts with the least covered file', () {
    // Arrange
    final report = LcovReport.parse(source);

    // Act
    final markdown = report.markdown(packageName: 'sample');

    // Assert
    expect(markdown, contains('## Coverage of `sample`'));
    expect(markdown, contains('66.7 % of the lines (4 of 6, 2 files).'));
    expect(
      markdown.indexOf('lib/a.dart'),
      lessThan(markdown.indexOf('lib/b.dart')),
    );
  });

  test('an empty report is fully covered', () {
    // Arrange
    final report = LcovReport.parse('');

    // Act
    final percent = report.percent;

    // Assert
    expect(percent, 100);
  });

  test('an absolute path is shown from its lib folder', () {
    // Arrange
    const file = FileCoverage(
      path: '/home/runner/work/caleb/packages/a/lib/src/a.dart',
      found: 1,
      hit: 1,
    );

    // Act
    final path = file.displayPath;

    // Assert
    expect(path, 'lib/src/a.dart');
  });
}
