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

import 'package:caleb_ci/src/analysis/package_kind.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:test/test.dart';

void main() {
  test('a pure Dart package is fetched with dart', () {
    // Arrange
    final pubspec = Pubspec.parse(directory: 'packages/core', source: 'name: core\n');

    // Act
    final kind = PackageKind.of(pubspec);

    // Assert
    expect(kind, PackageKind.dart);
    expect(kind.value, 'dart');
  });

  test('a package on the Flutter SDK is fetched with flutter', () {
    // Arrange
    final pubspec = Pubspec.parse(
      directory: 'packages/store',
      source: 'name: store\ndependencies:\n  flutter:\n    sdk: flutter\n',
    );

    // Act
    final kind = PackageKind.of(pubspec);

    // Assert
    expect(kind, PackageKind.flutter);
  });

  test('a package on an umbrella package needs Flutter without naming it', () {
    // Arrange
    final pubspec = Pubspec.parse(
      directory: 'example/services',
      source: 'name: services\ndependencies:\n  fiber_app_services:\n    path: ../../fiber_app_services\n',
    );

    // Act
    final kind = PackageKind.of(pubspec);

    // Assert
    expect(kind, PackageKind.flutter);
  });
}
