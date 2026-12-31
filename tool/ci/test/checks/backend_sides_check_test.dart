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

import 'package:caleb_ci/src/checks/backend_sides_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    final check = BackendSidesCheck(Workspace.load(repository: repository));
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  final repository = <String, String>{
    'packages/backend_engine/pubspec.yaml': pubspec(name: 'fiber_backend_engine'),
    'services/core/pubspec.yaml': pubspec(name: 'fiber_core_services'),
    'services/backend/pubspec.yaml': pubspec(
      name: 'fiber_backend_services',
      paths: <String, String>{
        'fiber_backend_engine': '../../packages/backend_engine',
        'fiber_core_services': '../core',
      },
    ),
    'targets/backend/pubspec.yaml': pubspec(
      name: 'fiber_backend',
      paths: <String, String>{'fiber_backend_engine': '../../packages/backend_engine'},
    ),
  };

  test('the server and the services that only share the engine pass', () {
    // Act
    final findings = run(repository);

    // Assert
    expect(findings, isEmpty);
  });

  test('fiber_backend that declares fiber_backend_services, even for its tests, fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'targets/backend/pubspec.yaml': pubspec(
        name: 'fiber_backend',
        paths: <String, String>{'fiber_backend_engine': '../../packages/backend_engine'},
        extra: 'dev_dependencies:\n  fiber_backend_services:\n    path: ../../services/backend\n',
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      startsWith('targets/backend/pubspec.yaml: dev_dependencies declares fiber_backend_services:'),
    );
  });

  test('fiber_backend_services that declares fiber_backend fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'services/backend/pubspec.yaml': pubspec(
        name: 'fiber_backend_services',
        paths: <String, String>{'fiber_backend': '../../targets/backend'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      'services/backend/pubspec.yaml: dependencies declares fiber_backend: the services take what they share '
      'with the server from fiber_backend_engine.',
    );
  });

  test('fiber_backend_engine that declares a package of services/ fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/backend_engine/pubspec.yaml': pubspec(
        name: 'fiber_backend_engine',
        paths: <String, String>{'fiber_core_services': '../../services/core'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      startsWith('packages/backend_engine/pubspec.yaml: dependencies declares fiber_core_services,'),
    );
  });
}
