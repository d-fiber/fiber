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

import 'package:caleb_ci/src/checks/services_kits_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    final check = ServicesKitsCheck(Workspace.load(repository: repository));
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  final repository = <String, String>{
    'packages/app/kit/money/pubspec.yaml': pubspec(
      name: 'fiber_money',
      paths: <String, String>{'fiber_common_kit': '../common'},
    ),
    'packages/app/kit/format/pubspec.yaml': pubspec(
      name: 'fiber_format',
      paths: <String, String>{'fiber_money': '../money'},
    ),
    'fiber/app/pubspec.yaml': pubspec(
      name: 'fiber_app',
      paths: <String, String>{
        'fiber_format': '../../packages/app/kit/format',
        'fiber_money': '../../packages/app/kit/money',
      },
    ),
    'fiber/services/pubspec.yaml': pubspec(
      name: 'fiber_services',
      paths: <String, String>{'fiber_logan': '../../packages/core/logan'},
    ),
    'packages/core/logan/pubspec.yaml': pubspec(name: 'fiber_logan'),
  };

  test('the app side declares the kits', () {
    // Act
    final findings = run(repository);

    // Assert
    expect(findings, isEmpty);
  });

  test('fiber_services that declares money or measure fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'fiber/services/pubspec.yaml': pubspec(
        name: 'fiber_services',
        paths: <String, String>{
          'fiber_measure': '../../packages/app/kit/measure',
          'fiber_money': '../../packages/app/kit/money',
        },
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      equals(
        'fiber/services/pubspec.yaml: dependencies declares fiber_measure, '
        'a kit of the app: keep the value in plain fields on the services '
        'side, and let the app turn it into the type of the kit.',
      ),
      startsWith(
        'fiber/services/pubspec.yaml: dependencies declares fiber_money,',
      ),
    ]);
  });

  test('a package of core, data or services that declares a kit fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/core/parity/pubspec.yaml': pubspec(
        name: 'fiber_parity',
        paths: <String, String>{'fiber_common_kit': '../../app/kit/common'},
      ),
      'packages/data/database/pubspec.yaml': pubspec(
        name: 'fiber_database',
        extra:
            'dev_dependencies:\n  fiber_money:\n'
            '    path: ../../app/kit/money\n',
      ),
      'packages/services/jobs/example/pubspec.yaml': pubspec(
        name: 'jobs_example',
        paths: <String, String>{'fiber_format': '../../../app/kit/format'},
      ),
      'packages/services/jobs/pubspec.yaml': pubspec(name: 'fiber_jobs'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith(
        'packages/core/parity/pubspec.yaml: dependencies declares '
        'fiber_common_kit,',
      ),
      startsWith(
        'packages/data/database/pubspec.yaml: dev_dependencies declares '
        'fiber_money,',
      ),
      startsWith(
        'packages/services/jobs/example/pubspec.yaml: dependencies declares '
        'fiber_format,',
      ),
    ]);
  });

  test('the services of a project that declare format fail', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'example/services/pubspec.yaml': pubspec(
        name: 'services',
        paths: <String, String>{
          'fiber_format': '../../packages/app/kit/format',
        },
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      startsWith(
        'example/services/pubspec.yaml: dependencies declares fiber_format,',
      ),
    );
  });
}
