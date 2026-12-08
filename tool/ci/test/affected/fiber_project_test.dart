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

import 'dart:convert';

import 'package:caleb_ci/src/affected/affected_packages.dart';
import 'package:caleb_ci/src/affected/affected_report.dart';
import 'package:test/test.dart';

import '../support/sample_fiber_project.dart';

void main() {
  Map<String, Map<String, Object?>> entriesOf(AffectedPackages affected) {
    final report = AffectedReport.of(
      affected: affected,
      files: sampleFiberProjectFiles.keys.toSet(),
    );
    final matrix = jsonDecode(report.matrixJson) as Map<String, Object?>;
    final include = (matrix['include']! as List<Object?>)
        .cast<Map<String, Object?>>();
    return <String, Map<String, Object?>>{
      for (final entry in include) entry['name']! as String: entry,
    };
  }

  test('the two parts of the example are packages of their own', () {
    // Arrange
    final workspace = sampleFiberProject();

    // Act
    final names = workspace.packages.map((package) => package.name);

    // Assert
    expect(names, <String>['app', 'services', 'fiber_app', 'fiber_services']);
    expect(workspace.named('app')!.example, isNull);
  });

  test('a change in fiber_services tests the services and the app', () {
    // Arrange
    final detector = AffectedDetector(sampleFiberProject());

    // Act
    final affected = detector.detect(<String>[
      'fiber_services/lib/fiber_services.dart',
    ]);

    // Assert
    expect(affected.packages.map((item) => item.package.name), <String>[
      'app',
      'services',
      'fiber_services',
    ]);
  });

  test('a change in the services tests the app that depends on them', () {
    // Arrange
    final detector = AffectedDetector(sampleFiberProject());

    // Act
    final affected = detector.detect(<String>[
      'example/services/lib/services.dart',
    ]);

    // Assert
    final app = affected.packages.singleWhere(
      (item) => item.package.name == 'app',
    );
    expect(app.reason, AffectedReason.dependency);
    expect(app.origin!.name, 'services');
  });

  test('the README of the example tests nothing', () {
    // Arrange
    final detector = AffectedDetector(sampleFiberProject());

    // Act
    final affected = detector.detect(<String>['example/README.md']);

    // Assert
    expect(affected.packages, isEmpty);
  });

  test('the services need Flutter and regenerate with fiber_services', () {
    // Arrange
    final affected = AffectedDetector(sampleFiberProject()).all(cause: 'test');

    // Act
    final services = entriesOf(affected)['services']!;

    // Assert
    expect(services['kind'], 'flutter');
    expect(services['test_runner'], 'flutter');
    expect(services['sqlite3mc'], isTrue);
    expect(services['codegen'], 'fiber_services');
    expect(services['codegen_path'], '.');
    expect(services['codegen_commands'], 'dart run fiber_services:build');
  });

  test('the app regenerates its routes, strings and assets', () {
    // Arrange
    final affected = AffectedDetector(sampleFiberProject()).all(cause: 'test');

    // Act
    final app = entriesOf(affected)['app']!;

    // Assert
    expect(app['kind'], 'flutter');
    expect(app['test_runner'], 'flutter');
    expect(app['codegen'], 'fiber_app');
    expect(app['codegen_path'], '.');
    expect((app['codegen_commands']! as String).split('\n'), <String>[
      'dart run fiber_app:build',
      'dart run fiber_app:strings lib/src/common/strings/strings.csv',
      'dart run fiber_app:assets',
    ]);
  });

  test('the umbrella packages themselves have nothing to regenerate', () {
    // Arrange
    final affected = AffectedDetector(sampleFiberProject()).all(cause: 'test');

    // Act
    final entries = entriesOf(affected);

    // Assert
    expect(entries['fiber_app']!['codegen'], 'none');
    expect(entries['fiber_services']!['codegen_path'], '');
  });
}
