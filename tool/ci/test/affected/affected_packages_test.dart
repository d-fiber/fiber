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

import 'package:caleb_ci/src/affected/affected_packages.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';
import '../support/sample_workspace.dart';

void main() {
  test('a change in a package tests it and every package depending on it', () {
    // Arrange
    final detector = AffectedDetector(sampleWorkspace());

    // Act
    final affected = detector.detect(<String>['packages/core/lib/core.dart']);

    // Assert
    final reasons = <String, AffectedReason>{for (final item in affected.packages) item.package.name: item.reason};
    expect(reasons, <String, AffectedReason>{
      'core': AffectedReason.changed,
      'shell': AffectedReason.dependency,
      'widgets': AffectedReason.dependency,
    });
    expect(affected.isFullRun, isFalse);
  });

  test('a dependent package names the changed package it comes from', () {
    // Arrange
    final detector = AffectedDetector(sampleWorkspace());

    // Act
    final affected = detector.detect(<String>['packages/core/lib/core.dart']);

    // Assert
    final shell = affected.packages.singleWhere((item) => item.package.name == 'shell');
    expect(shell.description, 'depends on a changed package (core)');
  });

  test('a documentation change tests only its package', () {
    // Arrange
    final detector = AffectedDetector(sampleWorkspace());

    // Act
    final affected = detector.detect(<String>['packages/core/README.md']);

    // Assert
    expect(affected.packages, hasLength(1));
    expect(affected.packages.single.reason, AffectedReason.documentation);
  });

  test('a file outside every package tests nothing', () {
    // Arrange
    final detector = AffectedDetector(sampleWorkspace());

    // Act
    final affected = detector.detect(<String>['README.md']);

    // Assert
    expect(affected.packages, isEmpty);
  });

  test('a change in the lock of a pub workspace tests its members and their dependents', () {
    // Arrange
    final repository = FixtureRepository.create(<String, String>{
      'fiber/forge/pubspec.yaml': 'name: forge_workspace\nworkspace:\n  - sdk\n  - sdk/server\n',
      'fiber/forge/sdk/pubspec.yaml': pubspec(name: 'sdk'),
      'fiber/forge/sdk/server/pubspec.yaml': pubspec(name: 'server', paths: <String, String>{'sdk': '..'}),
      'fiber/cli/pubspec.yaml': pubspec(name: 'cli', paths: <String, String>{'server': '../forge/sdk/server'}),
      'packages/lonely/pubspec.yaml': pubspec(name: 'lonely'),
    }).repository;
    final detector = AffectedDetector(Workspace.load(repository: repository));

    // Act
    final affected = detector.detect(<String>['fiber/forge/pubspec.lock']);

    // Assert
    final reasons = <String, AffectedReason>{for (final item in affected.packages) item.package.name: item.reason};
    expect(reasons, <String, AffectedReason>{
      'cli': AffectedReason.dependency,
      'sdk': AffectedReason.changed,
      'server': AffectedReason.changed,
    });
  });

  for (final trigger in <String>[
    '.github/workflows/ci.yaml',
    'tool/ci/bin/affected.dart',
    'analysis_options.yaml',
    'all_lint_rules.yaml',
  ]) {
    test('a change in $trigger tests every package', () {
      // Arrange
      final detector = AffectedDetector(sampleWorkspace());

      // Act
      final affected = detector.detect(<String>[trigger]);

      // Assert
      expect(affected.isFullRun, isTrue);
      expect(affected.packages, hasLength(5));
      expect(affected.packages.map((item) => item.reason).toSet(), <AffectedReason>{AffectedReason.fullRun});
    });
  }

  test('the analysis_options.yaml of a package is not a global trigger', () {
    // Arrange
    final detector = AffectedDetector(sampleWorkspace());

    // Act
    final affected = detector.detect(<String>['packages/lonely/analysis_options.yaml']);

    // Assert
    expect(affected.isFullRun, isFalse);
    expect(affected.packages.single.package.name, 'lonely');
  });
}
