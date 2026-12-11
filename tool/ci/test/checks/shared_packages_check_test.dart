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

  const shared = 'packages/shared/analytika';
  final repository = <String, String>{
    '$shared/foundation/pubspec.yaml': pubspec(name: 'fiber_analytika_foundation'),
    '$shared/app/pubspec.yaml': pubspec(
      name: 'fiber_analytika_app',
      paths: <String, String>{'fiber_analytika_foundation': '../foundation'},
    ),
    '$shared/services/pubspec.yaml': pubspec(
      name: 'fiber_analytika_services',
      paths: <String, String>{'fiber_analytika_foundation': '../foundation'},
    ),
    '$shared/app/lib/src/capture.dart': "import 'package:fiber_analytika_foundation/recording.dart';\n",
    'fiber/app/pubspec.yaml': pubspec(
      name: 'fiber_app',
      paths: <String, String>{'fiber_analytika_app': '../../$shared/app'},
    ),
    'fiber/services/pubspec.yaml': pubspec(
      name: 'fiber_services',
      paths: <String, String>{'fiber_analytika_services': '../../$shared/services'},
    ),
  };

  test('each side declares its own packages and the foundation', () {
    // Act
    final findings = run(repository);

    // Assert
    expect(findings, isEmpty);
  });

  test('a shared app that declares its services fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      '$shared/app/pubspec.yaml': pubspec(
        name: 'fiber_analytika_app',
        paths: <String, String>{
          'fiber_analytika_foundation': '../foundation',
          'fiber_analytika_services': '../services',
        },
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      '$shared/app/pubspec.yaml: dependencies declares '
      'fiber_analytika_services, of the services side: the app only sends '
      'what the user did, the services read, send and delete it.',
    );
  });

  test('a shared services that declares an app, even to test, fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      '$shared/services/pubspec.yaml': pubspec(
        name: 'fiber_analytika_services',
        paths: <String, String>{'fiber_analytika_foundation': '../foundation'},
        extra:
            'dev_dependencies:\n  fiber_analytika_app:\n'
            '    path: ../app\n  fiber_app:\n    path: ../../../../fiber/app\n',
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith(
        '$shared/services/pubspec.yaml: dev_dependencies declares '
        'fiber_analytika_app, of the app side',
      ),
      startsWith(
        '$shared/services/pubspec.yaml: dev_dependencies declares '
        'fiber_app, of the app side',
      ),
    ]);
  });

  test('fiber_app and fiber_services keep to their side of every family', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/shared/network_media/services/pubspec.yaml': pubspec(name: 'fiber_network_media_services'),
      'fiber/app/pubspec.yaml': pubspec(
        name: 'fiber_app',
        paths: <String, String>{
          'fiber_analytika_app': '../../$shared/app',
          'fiber_network_media_services': '../../packages/shared/network_media/services',
        },
      ),
      'fiber/services/pubspec.yaml': pubspec(
        name: 'fiber_services',
        paths: <String, String>{
          'fiber_analytika_services': '../../$shared/services',
          'fiber_analytika_app': '../../$shared/app',
        },
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith(
        'fiber/app/pubspec.yaml: dependencies declares '
        'fiber_network_media_services, of the services side',
      ),
      startsWith(
        'fiber/services/pubspec.yaml: dependencies declares '
        'fiber_analytika_app, of the app side',
      ),
    ]);
  });

  test('a foundation that declares a side fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      '$shared/foundation/pubspec.yaml': pubspec(
        name: 'fiber_analytika_foundation',
        paths: <String, String>{'fiber_services': '../../../../fiber/services'},
      ),
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings.single,
      '$shared/foundation/pubspec.yaml: dependencies declares '
      'fiber_services, of one side: a foundation is shared by the app and '
      'the services, and depends on neither.',
    );
  });

  test('the app side that imports the full foundation fails', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      '$shared/app/lib/src/capture.dart':
          "import 'package:fiber_analytika_foundation/recording.dart';\n"
          "import 'package:fiber_analytika_foundation/analytika_foundation.dart';\n",
      'fiber/app/lib/src/glue.dart': "export 'package:fiber_analytika_foundation/src/dao/visit_dao.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    const reason =
        ': the app side reaches fiber_analytika_foundation only through '
        'recording.dart; the rest belongs to the services.';
    const dao = 'package:fiber_analytika_foundation/src/dao/visit_dao.dart';
    const full = 'package:fiber_analytika_foundation/analytika_foundation.dart';
    expect(findings, <String>[
      'fiber/app/lib/src/glue.dart:1: imports $dao$reason',
      '$shared/app/lib/src/capture.dart:2: imports $full$reason',
    ]);
  });

  test('the tests of the app side read through the full foundation', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      '$shared/app/test/support/rows.dart': "import 'package:fiber_analytika_foundation/analytika_foundation.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  const media = 'packages/shared/network_media';
  final network = <String, String>{
    ...repository,
    '$media/foundation/pubspec.yaml': pubspec(name: 'fiber_network_media_foundation'),
    '$media/app/pubspec.yaml': pubspec(
      name: 'fiber_network_media_app',
      paths: <String, String>{'fiber_network_media_foundation': '../foundation'},
    ),
  };

  test('the image cache keeps itself through caching.dart and files.dart', () {
    // Arrange
    final files = <String, String>{
      ...network,
      '$media/app/lib/src/cache.dart':
          "import 'package:fiber_network_media_foundation/caching.dart';\n"
          "import 'package:fiber_network_media_foundation/files.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('the image cache that imports what the services own fails', () {
    // Arrange
    final files = <String, String>{
      ...network,
      '$media/app/lib/src/cache.dart':
          "import 'package:fiber_network_media_foundation/caching.dart';\n"
          "import 'package:fiber_network_media_foundation/network_media_foundation.dart';\n",
      'fiber/app/lib/src/media.dart': "import 'package:fiber_network_media_foundation/src/entry/media_usage.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    const reason =
        ': the app side reaches fiber_network_media_foundation only through '
        'caching.dart, files.dart; the rest belongs to the services.';
    const full = 'package:fiber_network_media_foundation/network_media_foundation.dart';
    const usage = 'package:fiber_network_media_foundation/src/entry/media_usage.dart';
    expect(findings, <String>[
      'fiber/app/lib/src/media.dart:1: imports $usage$reason',
      '$media/app/lib/src/cache.dart:2: imports $full$reason',
    ]);
  });

  test('a foundation that opens no library to the app is not limited', () {
    // Arrange
    final files = <String, String>{
      ...repository,
      'packages/shared/shelf/foundation/pubspec.yaml': pubspec(name: 'fiber_shelf_foundation'),
      'packages/shared/shelf/app/pubspec.yaml': pubspec(
        name: 'fiber_shelf_app',
        paths: <String, String>{'fiber_shelf_foundation': '../foundation'},
      ),
      'packages/shared/shelf/app/lib/src/shelf.dart':
          "import 'package:fiber_shelf_foundation/shelf_foundation.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });
}
