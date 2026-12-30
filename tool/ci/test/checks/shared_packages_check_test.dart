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

import 'package:caleb_ci/src/checks/shared_packages_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    final check = SharedPackagesCheck(Workspace.load(repository: repository));
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  final repository = <String, String>{
    'targets/app/pubspec.yaml': pubspec(
      name: 'fiber_app',
      extra: '  fiber_app_analytika: ^1.0.0\n  fiber_app_network_media: ^1.0.0\n',
    ),
    'targets/app/lib/src/capture.dart': "import 'package:fiber_analytika/recording.dart';\n",
    'fiber/services/pubspec.yaml': pubspec(
      name: 'fiber_app_services',
      extra: '  fiber_services_analytika: ^1.0.0\n  fiber_services_network_media: ^1.0.0\n',
    ),
  };

  test('each umbrella declares the packages of its own side', () {
    // Act
    final findings = run(repository);

    // Assert
    expect(findings, isEmpty);
  });

  test('fiber_app that declares a package of the services side fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'targets/app/pubspec.yaml': pubspec(name: 'fiber_app', extra: '  fiber_services_network_media: ^1.0.0\n'),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      'targets/app/pubspec.yaml: dependencies declares '
      'fiber_services_network_media, of the services side: the app only '
      'sends what the user did, the services read, send and delete it.',
    );
  });

  test('fiber_app_services that declares the app side, even to test, fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'fiber/services/pubspec.yaml': pubspec(
        name: 'fiber_app_services',
        paths: <String, String>{'fiber_app': '../app'},
        extra: 'dev_dependencies:\n  fiber_app_analytika: ^1.0.0\n',
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith('fiber/services/pubspec.yaml: dependencies declares fiber_app, of the app side'),
      startsWith('fiber/services/pubspec.yaml: dev_dependencies declares fiber_app_analytika, of the app side'),
    ]);
  });

  test('the example of fiber_app keeps to the app side too', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'targets/app/example/pubspec.yaml': pubspec(
        name: 'fiber_app_example',
        paths: <String, String>{'fiber_app': '../', 'fiber_app_services': '../../services'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      startsWith('targets/app/example/pubspec.yaml: dependencies declares fiber_app_services, of the services side'),
    );
  });

  test('fiber_app that imports the full foundation fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'targets/app/lib/src/capture.dart':
          "import 'package:fiber_analytika/recording.dart';\n"
          "import 'package:fiber_analytika/fiber_analytika.dart';\n",
      'targets/app/lib/src/glue.dart': "export 'package:fiber_analytika/src/dao/visit_dao.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    const reason =
        ': the app side reaches fiber_analytika only through '
        'recording.dart; the rest belongs to the services.';
    const dao = 'package:fiber_analytika/src/dao/visit_dao.dart';
    const full = 'package:fiber_analytika/fiber_analytika.dart';
    expect(findings, <String>[
      'targets/app/lib/src/capture.dart:2: imports $full$reason',
      'targets/app/lib/src/glue.dart:1: imports $dao$reason',
    ]);
  });

  test('the tests of fiber_app read through the full foundation', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'targets/app/test/support/rows.dart': "import 'package:fiber_analytika/fiber_analytika.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('the image cache keeps itself through caching.dart and files.dart', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'targets/app/lib/src/cache.dart':
          "import 'package:fiber_network_media/caching.dart';\n"
          "import 'package:fiber_network_media/files.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('fiber_app that imports what the services own of the media fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'targets/app/lib/src/media.dart': "import 'package:fiber_network_media/src/entry/media_usage.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      'targets/app/lib/src/media.dart:1: imports '
      'package:fiber_network_media/src/entry/media_usage.dart: the app side '
      'reaches fiber_network_media only through caching.dart, files.dart; '
      'the rest belongs to the services.',
    );
  });

  test('a foundation that opens no library to the app is not limited', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'targets/app/lib/src/shelf.dart': "import 'package:fiber_shelf/fiber_shelf.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });
}
