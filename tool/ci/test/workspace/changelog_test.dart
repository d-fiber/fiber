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

import 'package:caleb_ci/src/workspace/changelog.dart';
import 'package:test/test.dart';

void main() {
  const source =
      '# Changelog\n\n## [1.1.0] - 2026-11-28\n\n- Adds the router.\n'
      '- Fixes the cache.\n\n## 1.0.0\n\n- First version.\n';

  test('the latest version is the first heading with a version', () {
    // Arrange
    final changelog = Changelog(source);

    // Act
    final heading = changelog.latestHeading;

    // Assert
    expect(heading!.version, '1.1.0');
    expect(heading.line, 3);
  });

  test('the section of a version stops at the next heading', () {
    // Arrange
    final changelog = Changelog(source);

    // Act
    final section = changelog.section('1.1.0');

    // Assert
    expect(section, '- Adds the router.\n- Fixes the cache.');
  });

  test('the last section runs to the end of the file', () {
    // Arrange
    final changelog = Changelog(source);

    // Act
    final section = changelog.section('1.0.0');

    // Assert
    expect(section, '- First version.');
  });

  test('a version without heading has no section', () {
    // Arrange
    final changelog = Changelog(source);

    // Act
    final section = changelog.section('2.0.0');

    // Assert
    expect(section, isNull);
  });

  test('a pre-release version is read whole', () {
    // Arrange
    final changelog = Changelog('## 2.0.0-dev.1\n');

    // Act
    final version = changelog.latestVersion;

    // Assert
    expect(version, '2.0.0-dev.1');
  });
}
