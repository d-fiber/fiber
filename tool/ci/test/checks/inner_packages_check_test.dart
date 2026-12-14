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
      published: const <String>['parity'],
    );
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  final repository = <String, String>{
    'packages/log/pubspec.yaml': pubspec(name: 'log'),
    'packages/jobs/pubspec.yaml': pubspec(name: 'jobs', paths: <String, String>{'log': '../log'}),
    'packages/jobs/example/pubspec.yaml': pubspec(name: 'jobs_example', paths: <String, String>{'jobs': '../'}),
    'fiber_services/pubspec.yaml': pubspec(
      name: 'fiber_services',
      paths: <String, String>{'jobs': '../packages/jobs', 'log': '../packages/log'},
      extra: '  parity: ^1.0.0\n',
    ),
    'example/services/pubspec.yaml': pubspec(
      name: 'services',
      paths: <String, String>{'fiber_services': '../../fiber_services'},
    ),
    listFile: "const List<String> fiberInnerPackages = <String>['jobs', 'log', 'parity'];\n",
  };

  test('the umbrellas and the packages of the folder declare them', () {
    // Act
    final findings = run(repository);

    // Assert
    expect(findings, isEmpty);
  });

  test('a package outside the folder that declares one fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'example/services/pubspec.yaml': pubspec(
        name: 'services',
        paths: <String, String>{'fiber_services': '../../fiber_services', 'log': '../../packages/log'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      'example/services/pubspec.yaml: dependencies declares log, an inner '
      'package that only fiber_app and fiber_services declare.',
    );
  });

  test('a package nested in an umbrella declares one', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'fiber_services/devtools/pubspec.yaml': pubspec(
        name: 'services_devtools',
        paths: <String, String>{'log': '../../packages/log'},
      ),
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
      'fiber/forge/sdk/pubspec.yaml': pubspec(
        name: 'fiber_forge_sdk',
        paths: <String, String>{'log': '../../../packages/log'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('the example of an umbrella that declares one fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'fiber_services/example/pubspec.yaml': pubspec(
        name: 'fiber_services_example',
        paths: <String, String>{'log': '../../packages/log'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings.single, startsWith('fiber_services/example/pubspec.yaml: dependencies declares'));
  });

  test('a dev dependency on one fails too', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'cli/pubspec.yaml': pubspec(name: 'fiber_cli', extra: 'dev_dependencies:\n  jobs:\n    path: ../packages/jobs\n'),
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

  test('a package outside the folder that declares a published one fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'example/services/pubspec.yaml': pubspec(
        name: 'services',
        paths: <String, String>{'fiber_services': '../../fiber_services'},
        extra: '  parity: ^1.0.0\n',
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings.single, startsWith('example/services/pubspec.yaml: dependencies declares parity,'));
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
