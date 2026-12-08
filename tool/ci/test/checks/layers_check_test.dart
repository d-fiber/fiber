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

import 'package:caleb_ci/src/checks/layers_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    final check = LayersCheck(Workspace.load(repository: repository));
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  final repository = <String, String>{
    'packages/core/parity/pubspec.yaml': pubspec(name: 'fiber_parity'),
    'packages/data/database/pubspec.yaml': pubspec(
      name: 'fiber_database',
      paths: <String, String>{'fiber_parity': '../../core/parity'},
    ),
    'packages/core/json/pubspec.yaml': pubspec(name: 'fiber_json'),
    'packages/services/insights/pubspec.yaml': pubspec(
      name: 'fiber_insights',
      paths: <String, String>{'fiber_database': '../../data/database'},
    ),
    'fiber/services/pubspec.yaml': pubspec(
      name: 'fiber_services',
      paths: <String, String>{
        'fiber_insights': '../../packages/services/insights',
        'fiber_database': '../../packages/data/database',
        'fiber_json': '../../packages/core/json',
      },
    ),
    'fiber/app/pubspec.yaml': pubspec(
      name: 'fiber_app',
      paths: <String, String>{
        'fiber_database': '../../packages/data/database',
        'fiber_insights': '../../packages/services/insights',
      },
    ),
  };

  test('the services that build on data and core pass', () {
    // Act
    final findings = run(repository);

    // Assert
    expect(findings, isEmpty);
  });

  test('a package of core or data that declares a service fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/core/parity/pubspec.yaml': pubspec(
        name: 'fiber_parity',
        paths: <String, String>{'fiber_insights': '../../services/insights'},
      ),
      'packages/data/database/example/pubspec.yaml': pubspec(
        name: 'database_example',
        extra:
            'dev_dependencies:\n  fiber_services:\n'
            '    path: ../../../../fiber/services\n',
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      equals(
        'packages/core/parity/pubspec.yaml: dependencies declares '
        'fiber_insights, a package of the services: the services build on '
        'core and data, never the other way.',
      ),
      startsWith(
        'packages/data/database/example/pubspec.yaml: dev_dependencies '
        'declares fiber_services,',
      ),
    ]);
  });

  test('a shared package that declares a service fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/shared/media/foundation/pubspec.yaml': pubspec(
        name: 'fiber_media_foundation',
        paths: <String, String>{'fiber_insights': '../../../services/insights'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      'packages/shared/media/foundation/pubspec.yaml: dependencies declares '
      'fiber_insights, a package of the services: the services build on '
      'core and data, never the other way.',
    );
  });

  test('fiber_app or a package nested in it that declares json fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'fiber/app/pubspec.yaml': pubspec(
        name: 'fiber_app',
        extra:
            'dev_dependencies:\n  fiber_json:\n'
            '    path: ../../packages/core/json\n',
      ),
      'fiber/app/lints/pubspec.yaml': pubspec(
        name: 'fiber_app_lints',
        paths: <String, String>{'fiber_json': '../../../packages/core/json'},
      ),
      'fiber/app/example/assets/pubspec.yaml': pubspec(
        name: 'assets_example',
        paths: <String, String>{'fiber_json': '../../../../packages/core/json'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      equals(
        'fiber/app/pubspec.yaml: dev_dependencies declares fiber_json, which '
        'only the services use: the @Json models live in the services, '
        'and the app gets them from there.',
      ),
      startsWith(
        'fiber/app/example/assets/pubspec.yaml: dependencies declares '
        'fiber_json,',
      ),
      startsWith(
        'fiber/app/lints/pubspec.yaml: dependencies declares fiber_json,',
      ),
    ]);
  });
}
