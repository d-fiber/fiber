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
import 'dart:io';

import 'package:caleb_ci/src/checks/analyzer_plugins_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

const String _pluginDependency = '  analysis_server_plugin: ^0.3.26\n';

void main() {
  List<String> run(FixtureRepository fixture) {
    final repository = fixture.repository;
    final check = AnalyzerPluginsCheck(Workspace.load(repository: repository));
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  final repository = <String, String>{
    'packages/core/parity/pubspec.yaml': pubspec(name: 'fiber_parity'),
    'packages/core/logan/pubspec.yaml': pubspec(
      name: 'fiber_logan',
      extra: '  sqlite3: ^3.9.2\n',
    ),
    'fiber/app/pubspec.yaml': pubspec(
      name: 'fiber_app',
      paths: <String, String>{
        'fiber_app_lints': 'lints',
        'fiber_logan': '../../packages/core/logan',
      },
      extra: '  flutter:\n    sdk: flutter\n',
    ),
    'fiber/app/lints/pubspec.yaml': pubspec(
      name: 'fiber_app_lints',
      paths: <String, String>{'fiber_parity': '../../../packages/core/parity'},
      extra: _pluginDependency,
    ),
  };

  test('a plugin of pure Dart passes, whatever its dependents need', () {
    // Arrange
    final fixture = FixtureRepository.create(repository);

    // Act
    final findings = run(fixture);

    // Assert
    expect(findings, isEmpty);
  });

  test('a plugin that reaches a package with hooks through a path fails', () {
    // Arrange
    final fixture = FixtureRepository.create(<String, String>{
      ...repository,
      'fiber/app/lints/pubspec.yaml': pubspec(
        name: 'fiber_app_lints',
        paths: <String, String>{'fiber_logan': '../../../packages/core/logan'},
        extra: _pluginDependency,
      ),
    });

    // Act
    final findings = run(fixture);

    // Assert
    expect(findings, hasLength(1));
    expect(
      findings.single,
      'fiber/app/lints/pubspec.yaml: fiber_app_lints is an analyzer plugin, '
      'but fiber_app_lints -> fiber_logan declares sqlite3, which has '
      'build hooks: the analysis server cannot compile it.',
    );
  });

  test('a plugin that declares Flutter fails', () {
    // Arrange
    final fixture = FixtureRepository.create(<String, String>{
      ...repository,
      'fiber/app/lints/pubspec.yaml': pubspec(
        name: 'fiber_app_lints',
        extra: '$_pluginDependency  flutter:\n    sdk: flutter\n',
      ),
    });

    // Act
    final findings = run(fixture);

    // Assert
    expect(findings, hasLength(1));
    expect(
      findings.single,
      'fiber/app/lints/pubspec.yaml: fiber_app_lints is an analyzer plugin, '
      'but fiber_app_lints declares flutter from an SDK: the analysis '
      'server cannot compile it.',
    );
  });

  test('a package of the repository with a hook/build.dart fails', () {
    // Arrange
    final fixture = FixtureRepository.create(<String, String>{
      ...repository,
      'packages/core/parity/hook/build.dart': 'void main() {}\n',
    });

    // Act
    final findings = run(fixture);

    // Assert
    expect(findings, hasLength(1));
    expect(
      findings.single,
      'fiber/app/lints/pubspec.yaml: fiber_app_lints is an analyzer plugin, '
      'but fiber_app_lints -> fiber_parity has build hooks: the analysis '
      'server cannot compile it.',
    );
  });

  test('the tests and the tools of a plugin may need Flutter', () {
    // Arrange
    final fixture = FixtureRepository.create(<String, String>{
      ...repository,
      'fiber/app/lints/pubspec.yaml':
          '${pubspec(name: 'fiber_app_lints', extra: _pluginDependency)}'
          'dev_dependencies:\n'
          '  flutter_test:\n'
          '    sdk: flutter\n',
    });

    // Act
    final findings = run(fixture);

    // Assert
    expect(findings, isEmpty);
  });

  test('a resolved hosted package with hooks fails', () {
    // Arrange
    final fixture = FixtureRepository.create(repository);
    final hosted = Directory.systemTemp.createTempSync('hosted_');
    addTearDown(() => hosted.deleteSync(recursive: true));
    File(p.join(hosted.path, 'hook', 'build.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('void main() {}\n');
    fixture.write(<String, String>{
      'fiber/app/lints/.dart_tool/package_config.json': jsonEncode(
        <String, Object>{
          'configVersion': 2,
          'packages': <Map<String, String>>[
            <String, String>{
              'name': 'native_thing',
              'rootUri': Uri.directory(hosted.path).toString(),
            },
            <String, String>{'name': 'fiber_app_lints', 'rootUri': '../'},
          ],
        },
      ),
    });

    // Act
    final findings = run(fixture);

    // Assert
    expect(findings, hasLength(1));
    expect(
      findings.single,
      'fiber/app/lints/pubspec.yaml: fiber_app_lints is an analyzer plugin, '
      'but its resolution holds native_thing, which has build hooks: the '
      'analysis server cannot compile it.',
    );
  });

  test('a resolution that holds Flutter fails', () {
    // Arrange
    final fixture = FixtureRepository.create(repository)
      ..write(<String, String>{
        'fiber/app/lints/.dart_tool/package_config.json': jsonEncode(
          <String, Object>{
            'configVersion': 2,
            'packages': <Map<String, String>>[
              <String, String>{
                'name': 'sky_engine',
                'rootUri': 'file:///flutter/bin/cache/pkg/sky_engine/',
              },
            ],
          },
        ),
      });

    // Act
    final findings = run(fixture);

    // Assert
    expect(findings, hasLength(1));
    expect(
      findings.single,
      'fiber/app/lints/pubspec.yaml: fiber_app_lints is an analyzer plugin, '
      'but its resolution holds sky_engine, a package of Flutter: the '
      'analysis server cannot compile it.',
    );
  });
}
