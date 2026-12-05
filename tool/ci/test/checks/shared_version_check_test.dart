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

import 'package:caleb_ci/src/checks/shared_version_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    final check = SharedVersionCheck(
      workspace: Workspace.load(repository: repository),
    );
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  test('fiber_app and fiber_services with one version pass', () {
    // Arrange
    final files = <String, String>{
      'fiber_app/pubspec.yaml': pubspec(name: 'fiber_app', version: '1.1.0'),
      'fiber_services/pubspec.yaml': pubspec(
        name: 'fiber_services',
        version: '1.1.0',
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('different versions are a finding on fiber_services', () {
    // Arrange
    final files = <String, String>{
      'fiber_app/pubspec.yaml': pubspec(name: 'fiber_app', version: '1.1.0'),
      'fiber_services/pubspec.yaml': pubspec(name: 'fiber_services'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings.single, startsWith('fiber_services/pubspec.yaml:'));
    expect(findings.single, contains('version 1.0.0'));
    expect(findings.single, contains('1.1.0'));
  });

  test('fiber_cli on another version is a finding on fiber_cli', () {
    // Arrange
    final files = <String, String>{
      'fiber_app/pubspec.yaml': pubspec(name: 'fiber_app', version: '1.1.0'),
      'fiber_services/pubspec.yaml': pubspec(
        name: 'fiber_services',
        version: '1.1.0',
      ),
      'cli/pubspec.yaml': pubspec(name: 'fiber_cli'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings.single, startsWith('cli/pubspec.yaml:'));
  });

  test('a repository without the released packages has no finding', () {
    // Arrange
    final files = <String, String>{'a/pubspec.yaml': pubspec(name: 'a')};

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });
}
