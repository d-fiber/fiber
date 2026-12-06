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

import 'package:caleb_ci/src/checks/comments/comment_scanner.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final repository = Repository.locate();
  final yamlFiles = repository
      .files()
      .where(
        (path) =>
            path.startsWith('.github/') &&
            (path.endsWith('.yaml') || path.endsWith('.yml')),
      )
      .toList();
  final workflows = yamlFiles
      .where((path) => path.startsWith('.github/workflows/'))
      .toList();

  YamlMap load(String path) => loadYaml(repository.read(path)) as YamlMap;

  test('the repository has its workflows', () {
    // Arrange
    const expected = <String>[
      '.github/workflows/ci.yaml',
      '.github/workflows/publish.yaml',
      '.github/workflows/release.yaml',
    ];

    // Act
    final found = workflows.toSet();

    // Assert
    expect(found, containsAll(expected));
  });

  for (final path in yamlFiles) {
    test('$path is valid YAML without comment', () {
      // Arrange
      final source = repository.read(path);

      // Act
      final document = loadYaml(source);
      final comments = const YamlCommentScanner().commentLines(source);

      // Assert
      expect(document, isA<YamlMap>());
      expect(comments, isEmpty);
    });
  }

  for (final path in workflows) {
    test('$path declares its triggers and minimal permissions', () {
      // Arrange
      final workflow = load(path);

      // Act
      final jobs = workflow['jobs'] as YamlMap;

      // Assert
      expect(workflow['on'], isNotNull);
      expect(workflow['permissions'], isA<YamlMap>());
      for (final entry in jobs.entries) {
        final job = entry.value as YamlMap;
        expect(job['runs-on'], isNotNull, reason: '${entry.key} has a runner');
        expect(
          job.containsKey('permissions'),
          isTrue,
          reason: '${entry.key} declares its permissions',
        );
      }
    });

    test('$path pins every action it uses to a version', () {
      // Arrange
      final uses = RegExp(
        r'^\s*(?:-\s+)?uses:\s*(\S+)',
        multiLine: true,
      ).allMatches(repository.read(path)).map((match) => match.group(1)!);

      // Act
      final unpinned = uses.where(
        (action) => !action.startsWith('./') && !action.contains('@'),
      );

      // Assert
      expect(unpinned, isEmpty);
    });
  }

  test('the publish workflow runs on the shared tag v<version>', () {
    // Arrange
    final workflow = load('.github/workflows/publish.yaml');

    // Act
    final push = (workflow['on'] as YamlMap)['push'] as YamlMap;

    // Assert
    expect(push['tags'], <String>['v[0-9]+.[0-9]+.[0-9]+*']);
  });

  test('the release and CI workflows check the shared version', () {
    // Arrange
    const command = 'dart run bin/check_shared_version.dart';

    // Act
    final release = repository.read('.github/workflows/release.yaml');
    final ci = repository.read('.github/workflows/ci.yaml');

    // Assert
    expect(release, contains(command));
    expect(ci, contains(command));
  });

  test('the release workflow attaches fiber for macOS, Linux and Windows', () {
    // Arrange
    final workflow = load('.github/workflows/release.yaml');

    // Act
    final job = (workflow['jobs'] as YamlMap)['executables'] as YamlMap;
    final include =
        ((job['strategy'] as YamlMap)['matrix'] as YamlMap)['include']
            as YamlList;
    final runners = <Object?>[
      for (final entry in include) (entry as YamlMap)['os'],
    ];

    // Assert
    expect(runners, <String>[
      'ubuntu-latest',
      'macos-latest',
      'windows-latest',
    ]);
    expect(
      repository.read('.github/workflows/release.yaml'),
      contains('dart compile exe bin/fiber.dart'),
    );
  });

  test('a new version of fiber_cli starts the release workflow', () {
    // Arrange
    final workflow = load('.github/workflows/release.yaml');

    // Act
    final push = (workflow['on'] as YamlMap)['push'] as YamlMap;

    // Assert
    expect(push['paths'], contains('fiber/cli/pubspec.yaml'));
  });

  test('the setup action installs an exact Flutter version by default', () {
    // Arrange
    final action = load('.github/actions/setup-flutter/action.yml');

    // Act
    final inputs = action['inputs'] as YamlMap;
    final version = (inputs['flutter-version'] as YamlMap)['default'];
    final steps = (action['runs'] as YamlMap)['steps'] as YamlList;
    final resolve = steps.cast<YamlMap>().first;
    final fallback = (resolve['env'] as YamlMap)['DEFAULT_VERSION'];

    // Assert
    expect(version, matches(RegExp(r'^\d+\.\d+\.\d+$')));
    expect(fallback, version);
  });

  test('the weekly run of the CI uses the latest stable Flutter', () {
    // Arrange
    final workflow = load('.github/workflows/ci.yaml');

    // Act
    final env = workflow['env'] as YamlMap;

    // Assert
    expect(env['FLUTTER_TRACK'], contains("'schedule' && 'stable'"));
  });
}
