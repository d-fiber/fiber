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

import 'package:caleb_ci/src/checks/inner_packages_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  const listFile = 'cli/lib/inner.dart';

  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    final check = InnerPackagesCheck(
      workspace: Workspace.load(repository: repository),
      listFiles: const <String>[listFile],
      inner: const <String>['jobs', 'log', 'parity'],
    );
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  final repository = <String, String>{
    'fiber_app_services/pubspec.yaml': pubspec(
      name: 'fiber_app_services',
      extra: '  jobs: ^1.0.0\n  log: ^1.0.0\n  parity: ^1.0.0\n',
    ),
    'example/services/pubspec.yaml': pubspec(
      name: 'services',
      paths: <String, String>{'fiber_app_services': '../../fiber_app_services'},
    ),
    listFile: "const List<String> fiberInnerPackages = <String>['jobs', 'log', 'parity'];\n",
  };

  test('the umbrellas declare them', () {
    // Act
    final findings = run(repository);

    // Assert
    expect(findings, isEmpty);
  });

  test('another package that declares one fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'example/services/pubspec.yaml': pubspec(
        name: 'services',
        paths: <String, String>{'fiber_app_services': '../../fiber_app_services'},
        extra: '  log: ^1.0.0\n',
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      'example/services/pubspec.yaml: dependencies declares log, an inner '
      'package that only fiber_app, fiber_app_services and fiber_backend declare.',
    );
  });

  test('the backend umbrella declares them', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'targets/backend/pubspec.yaml': pubspec(name: 'fiber_backend', extra: '  log: ^1.0.0\n  parity: ^1.0.0\n'),
      'targets/backend/tool/lints/backend_project/pubspec.yaml': pubspec(
        name: 'backend_project',
        extra: '  log: ^1.0.0\n',
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('a backend beside the backend umbrella that declares one fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'targets/backend/pubspec.yaml': pubspec(name: 'fiber_backend', extra: '  log: ^1.0.0\n'),
      'example/backend/pubspec.yaml': pubspec(name: 'backend', extra: '  parity: ^1.0.0\n'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      'example/backend/pubspec.yaml: dependencies declares parity, an inner '
      'package that only fiber_app, fiber_app_services and fiber_backend declare.',
    );
  });

  test('a package nested in an umbrella declares one', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'fiber_app_services/devtools/pubspec.yaml': pubspec(name: 'services_devtools', extra: '  log: ^1.0.0\n'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('a package of fiber forge declares one', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'fiber/forge/sdk/pubspec.yaml': pubspec(name: 'forge_sdk', extra: '  log: ^1.0.0\n'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('an analyzer plugin of lints and its example declare one', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'lints/targets/app/pubspec.yaml': pubspec(name: 'app_lints', extra: '  parity: ^1.0.0\n'),
      'lints/core/example/pubspec.yaml': pubspec(name: 'lint_example', extra: '  log: ^1.0.0\n'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('an inner package, its example and its fixtures declare one', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/core/log/pubspec.yaml': pubspec(name: 'log', extra: '  parity: ^1.0.0\n'),
      'packages/core/log/example/pubspec.yaml': pubspec(name: 'log_example', extra: '  log: ^1.0.0\n'),
      'packages/core/parity/.fixtures/pubspec.yaml': pubspec(name: 'parity_fixtures', extra: '  parity: ^1.0.0\n'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('a services package and its example declare one', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'services/core/pubspec.yaml': pubspec(name: 'core_services', extra: '  log: ^1.0.0\n'),
      'services/backend/pubspec.yaml': pubspec(name: 'backend_services', extra: '  log: ^1.0.0\n'),
      'services/backend/example/services/pubspec.yaml': pubspec(name: 'backend_example', extra: '  log: ^1.0.0\n'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('the example of the umbrella in services/ that declares one fails', () {
    // Arrange
    final files = <String, String>{
      for (final MapEntry(:key, :value) in repository.entries)
        if (!key.startsWith('fiber_app_services/')) key: value,
      'services/app/pubspec.yaml': pubspec(name: 'fiber_app_services', extra: '  log: ^1.0.0\n'),
      'services/app/example/pubspec.yaml': pubspec(name: 'fiber_services_example', extra: '  log: ^1.0.0\n'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings.single, startsWith('services/app/example/pubspec.yaml: dependencies declares log'));
  });

  test('the example of an umbrella that declares one fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'fiber_app_services/example/pubspec.yaml': pubspec(name: 'fiber_services_example', extra: '  log: ^1.0.0\n'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings.single, startsWith('fiber_app_services/example/pubspec.yaml: dependencies declares'));
  });

  test('a dev dependency on one fails too', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'cli/pubspec.yaml': pubspec(name: 'fiber_command', extra: 'dev_dependencies:\n  jobs: ^1.0.0\n'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings.single, startsWith('cli/pubspec.yaml: dev_dependencies declares jobs,'));
  });

  test('a list that misses a package or holds another one fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      listFile: "const List<String> fiberInnerPackages = <String>['jobs', 'old', 'parity'];\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <String>[
      '$listFile: fiberInnerPackages misses log, an inner package.',
      '$listFile: fiberInnerPackages holds old, which is not an inner package.',
    ]);
  });

  test('a list file without the list fails', () {
    // Arrange
    final files = <String, String>{...repository, listFile: 'const int other = 1;\n'};

    // Act
    final findings = run(files);

    // Assert
    expect(findings.single, '$listFile: declares no list fiberInnerPackages.');
  });
}
