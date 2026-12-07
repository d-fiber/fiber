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

import 'package:caleb_ci/src/checks/daemon_dependents_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    final check = DaemonDependentsCheck(Workspace.load(repository: repository));
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  final repository = <String, String>{
    'packages/services/daemon/pubspec.yaml': pubspec(name: 'fiber_daemon'),
    'packages/services/daemon/example/pubspec.yaml': pubspec(
      name: 'daemon_example',
      paths: <String, String>{'fiber_daemon': '../'},
    ),
    'packages/services/core/pubspec.yaml': pubspec(
      name: 'fiber_service_core',
      paths: <String, String>{'fiber_daemon': '../daemon'},
    ),
    'packages/core/logan/pubspec.yaml': pubspec(name: 'fiber_logan'),
  };

  test('service_core and the example of daemon declare it', () {
    // Act
    final findings = run(repository);

    // Assert
    expect(findings, isEmpty);
  });

  test('another package that declares daemon fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/core/logan/pubspec.yaml': pubspec(
        name: 'fiber_logan',
        paths: <String, String>{'fiber_daemon': '../../services/daemon'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      'packages/core/logan/pubspec.yaml: dependencies declares fiber_daemon, '
      'which only fiber_service_core declares: take what the device tells '
      'through an interface of this package, which service_core fills from '
      'daemon.',
    );
  });

  test('a dev dependency or an example that declares daemon fails too', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/app/ui/network_image/pubspec.yaml': pubspec(
        name: 'fiber_network_image',
        extra:
            'dev_dependencies:\n  fiber_daemon:\n'
            '    path: ../../../services/daemon\n',
      ),
      'packages/core/logan/example/pubspec.yaml': pubspec(
        name: 'logan_example',
        paths: <String, String>{
          'fiber_logan': '../',
          'fiber_daemon': '../../../services/daemon',
        },
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith(
        'packages/app/ui/network_image/pubspec.yaml: dev_dependencies declares '
        'fiber_daemon,',
      ),
      startsWith(
        'packages/core/logan/example/pubspec.yaml: dependencies declares '
        'fiber_daemon,',
      ),
    ]);
  });
}
