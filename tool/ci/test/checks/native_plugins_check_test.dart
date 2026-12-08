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

import 'package:caleb_ci/src/checks/native_plugins_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    final check = NativePluginsCheck(Workspace.load(repository: repository));
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  String plugin({required String name, required List<String> platforms}) =>
      pubspec(
        name: name,
        extra: <String>[
          'flutter:',
          '  plugin:',
          '    platforms:',
          for (final platform in platforms) ...<String>[
            '      $platform:',
            '        pluginClass: DaemonPlugin',
          ],
          '',
        ].join('\n'),
      );

  final repository = <String, String>{
    'packages/services/core/pubspec.yaml': plugin(
      name: 'fiber_service_core',
      platforms: <String>['android', 'ios', 'macos', 'windows', 'linux'],
    ),
    'packages/services/core/example/pubspec.yaml': pubspec(
      name: 'service_core_example',
      paths: <String, String>{'fiber_service_core': '../'},
    ),
    'packages/core/logan/pubspec.yaml': pubspec(name: 'fiber_logan'),
  };

  test('service_core alone is a plugin', () {
    // Act
    final findings = run(repository);

    // Assert
    expect(findings, isEmpty);
  });

  test('another package with platforms under flutter: plugin: fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/core/logan/pubspec.yaml': plugin(
        name: 'fiber_logan',
        platforms: <String>['android', 'ios'],
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      'packages/core/logan/pubspec.yaml: flutter: plugin: declares the '
      'platforms android, ios, which only fiber_service_core declares: read '
      'the device through the native code of service_core.',
    );
  });

  test('a flutter section without plugin passes', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/core/logan/pubspec.yaml': pubspec(
        name: 'fiber_logan',
        extra: 'flutter:\n  uses-material-design: true\n',
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });
}
