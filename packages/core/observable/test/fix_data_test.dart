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

@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('dart fix writes the new names of observable, imported directly or through an umbrella', () async {
    // Arrange
    final dart = Platform.resolvedExecutable;
    // The fixture stands for fiber_app, so its pubspec.yaml is written for the test only: a tracked one would be a
    // second fiber_app in the repository, and pana then fails to verify the repository of fiber_app.
    File('.fixtures/reexport_app/pubspec_fixture.yaml').copySync('.fixtures/reexport_app/pubspec.yaml');
    final fixtures = await Process.run(dart, <String>['pub', 'get'], workingDirectory: '.fixtures');
    final services = await Process.run(dart, <String>['pub', 'get'], workingDirectory: '.fixtures/reexport');
    final app = await Process.run(dart, <String>['pub', 'get'], workingDirectory: '.fixtures/reexport_app');

    // Act
    final result = await Process.run(dart, <String>['fix', '--compare-to-golden', '.'], workingDirectory: '.fixtures');

    // Assert
    expect(
      <int>[fixtures.exitCode, services.exitCode, app.exitCode, result.exitCode],
      <int>[0, 0, 0, 0],
      reason: '${fixtures.stderr}${services.stderr}${app.stderr}${result.stdout}${result.stderr}',
    );
  }, timeout: const Timeout(Duration(minutes: 2)));
}
