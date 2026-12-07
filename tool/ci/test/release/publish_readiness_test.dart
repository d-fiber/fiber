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

import 'package:caleb_ci/src/release/publish_readiness.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:test/test.dart';

void main() {
  Pubspec parse(String source) =>
      Pubspec.parse(directory: 'fiber_app', source: source);

  test('a package with hosted dependencies only is ready', () {
    // Arrange
    final pubspec = parse(
      'name: fiber_app\nversion: 1.0.1\ndependencies:\n  meta: ^1.16.0\n'
      '  flutter:\n    sdk: flutter\n',
    );

    // Act
    final readiness = PublishReadiness.of(
      pubspec: pubspec,
      tagVersion: '1.0.1',
    );

    // Assert
    expect(readiness.isReady, isTrue);
  });

  test('publish_to none, path and git dependencies are blockers', () {
    // Arrange
    final pubspec = parse(
      'name: fiber_app\nversion: 1.0.1\npublish_to: none\ndependencies:\n'
      '  fiber_network_image:\n    path: ../packages/app/ui/network_image\n'
      '  other:\n    git: https://example.com/other.git\n',
    );

    // Act
    final readiness = PublishReadiness.of(pubspec: pubspec);

    // Assert
    expect(
      readiness.blockers.map((blocker) => blocker.kind),
      <PublishBlockerKind>[
        PublishBlockerKind.privatePackage,
        PublishBlockerKind.pathDependency,
        PublishBlockerKind.gitDependency,
      ],
    );
    expect(
      readiness.blockers[1].detail,
      contains('packages/app/ui/network_image'),
    );
  });

  test('a tag that does not match the version is a blocker', () {
    // Arrange
    final pubspec = parse('name: fiber_app\nversion: 1.0.1\n');

    // Act
    final readiness = PublishReadiness.of(
      pubspec: pubspec,
      tagVersion: '1.0.2',
    );

    // Assert
    expect(readiness.blockers.single.kind, PublishBlockerKind.versionMismatch);
  });

  test('the explanation names the git tag apps can already use', () {
    // Arrange
    final pubspec = parse(
      'name: fiber_app\nversion: 1.0.1\ndependencies:\n'
      '  provider:\n    path: ../provider\n',
    );

    // Act
    final explanation = PublishReadiness.of(pubspec: pubspec).explanation();

    // Assert
    expect(explanation, contains('ref: v1.0.1'));
    expect(explanation, contains('path: fiber_app'));
  });
}
