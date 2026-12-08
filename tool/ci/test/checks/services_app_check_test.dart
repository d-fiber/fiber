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

import 'package:caleb_ci/src/checks/services_app_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    final check = ServicesAppCheck(Workspace.load(repository: repository));
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  final repository = <String, String>{
    'fiber/app/pubspec.yaml': pubspec(
      name: 'fiber_app',
      paths: <String, String>{'fiber_logan': '../../packages/core/logan'},
    ),
    'example/app/pubspec.yaml': pubspec(
      name: 'app',
      paths: <String, String>{'fiber_app': '../../fiber/app'},
    ),
    'fiber/services/pubspec.yaml': pubspec(
      name: 'fiber_services',
      paths: <String, String>{'fiber_logan': '../../packages/core/logan'},
    ),
    'packages/core/logan/pubspec.yaml': pubspec(name: 'fiber_logan'),
  };

  test('only the app side declares fiber_app', () {
    // Act
    final findings = run(repository);

    // Assert
    expect(findings, isEmpty);
  });

  test('fiber_services that declares fiber_app fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'fiber/services/pubspec.yaml': pubspec(
        name: 'fiber_services',
        paths: <String, String>{'fiber_app': '../app'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      'fiber/services/pubspec.yaml: dependencies declares fiber_app, the app '
      'side: keep an amount or a measure in plain fields on the services '
      'side, and let the app turn it into its type.',
    );
  });

  test('a package of core, data or services that declares it fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/core/parity/pubspec.yaml': pubspec(
        name: 'fiber_parity',
        paths: <String, String>{'fiber_app': '../../../fiber/app'},
      ),
      'packages/data/database/pubspec.yaml': pubspec(
        name: 'fiber_database',
        extra:
            'dev_dependencies:\n  fiber_app:\n'
            '    path: ../../../fiber/app\n',
      ),
      'packages/services/insights/example/pubspec.yaml': pubspec(
        name: 'insights_example',
        paths: <String, String>{'fiber_app': '../../../../fiber/app'},
      ),
      'packages/services/insights/pubspec.yaml': pubspec(
        name: 'fiber_insights',
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith(
        'packages/core/parity/pubspec.yaml: dependencies declares '
        'fiber_app,',
      ),
      startsWith(
        'packages/data/database/pubspec.yaml: dev_dependencies declares '
        'fiber_app,',
      ),
      startsWith(
        'packages/services/insights/example/pubspec.yaml: dependencies '
        'declares '
        'fiber_app,',
      ),
    ]);
  });

  test('a shared package that declares fiber_app fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/shared/media/app/pubspec.yaml': pubspec(
        name: 'fiber_media_app',
        paths: <String, String>{'fiber_app': '../../../../fiber/app'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      startsWith(
        'packages/shared/media/app/pubspec.yaml: dependencies declares '
        'fiber_app,',
      ),
    );
  });

  test('the services of a project that declare fiber_app fail', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'example/services/pubspec.yaml': pubspec(
        name: 'services',
        paths: <String, String>{'fiber_app': '../../fiber/app'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      startsWith(
        'example/services/pubspec.yaml: dependencies declares fiber_app,',
      ),
    );
  });
}
