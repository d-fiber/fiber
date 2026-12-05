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

import 'package:caleb_ci/src/checks/version_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    final check = VersionCheck(Workspace.load(repository: repository));
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  test('a version equal to the first heading passes', () {
    // Arrange
    final files = <String, String>{
      'a/pubspec.yaml': pubspec(name: 'a', version: '1.2.0'),
      'a/CHANGELOG.md': '## 1.2.0\n\n- New.\n\n## 1.1.0\n',
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('a version ahead of the changelog is a finding on the heading', () {
    // Arrange
    final files = <String, String>{
      'a/pubspec.yaml': pubspec(name: 'a', version: '1.3.0'),
      'a/CHANGELOG.md': '# Changes\n\n## 1.2.0\n',
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings.single, startsWith('a/CHANGELOG.md:3:'));
  });

  test('a package with a version and no changelog is a finding', () {
    // Arrange
    final files = <String, String>{'a/pubspec.yaml': pubspec(name: 'a')};

    // Act
    final findings = run(files);

    // Assert
    expect(findings.single, contains('no CHANGELOG.md'));
  });

  test('an example without version is not checked', () {
    // Arrange
    final files = <String, String>{
      'a/pubspec.yaml': pubspec(name: 'a'),
      'a/CHANGELOG.md': '## 1.0.0\n',
      'a/example/pubspec.yaml': 'name: a_example\n',
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });
}
