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

import 'package:caleb_ci/src/checks/services_sources_check.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    const check = ServicesSourcesCheck();
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  const src = 'fiber/services/lib/src';

  final layout = <String, String>{
    '$src/service/service_impl.dart': 'abstract class ServiceImpl {}\n',
    '$src/device/models/network/device_network.dart': 'final class DeviceNetwork {}\n',
    '$src/device/platforms/log/android/android_log.dart': 'final class AndroidLog {}\n',
    '$src/device/a/b/c/d/e/f/g/h/i/ten_levels.dart': 'final class TenLevels {}\n',
    '$src/jobs/jobs.dart': "import 'package:fiber_app_services/src/device/daemon.dart';\n",
    '$src/preferences/preferences.dart': 'final class Preferences {}\n',
    '$src/testing/in_memory_database.dart': 'void openInMemoryDatabase() {}\n',
    '$src/tooling/services/writing/services_writer.dart':
        "import 'package:fiber_app_services/src/service/service_impl.dart';\n",
    'fiber/services/test/src/device/models/network/deep/x_test.dart': 'void main() {}\n',
  };

  test('the families and ten levels pass', () {
    // Act
    final findings = run(layout);

    // Assert
    expect(findings, isEmpty);
  });

  test('a folder or a file outside the families fails', () {
    // Arrange
    final files = <String, String>{
      ...layout,
      '$src/core/daemon/daemon.dart': 'final class Daemon {}\n',
      '$src/services.dart': 'void start() {}\n',
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith('$src/core/daemon/daemon.dart: core is not a family of $src:'),
      startsWith('$src/services.dart: a file directly in $src:'),
    ]);
  });

  test('an eleventh folder below lib/src fails', () {
    // Arrange
    final files = <String, String>{...layout, '$src/jobs/a/b/c/d/e/f/g/h/i/j/run_worker.dart': 'void runWorker() {}\n'};

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[startsWith('$src/jobs/a/b/c/d/e/f/g/h/i/j/run_worker.dart: 11 folders')]);
  });

  test('a runtime file that imports tooling fails, in any form', () {
    // Arrange
    const writer = 'package:fiber_app_services/src/tooling/services/writing/services_writer.dart';
    final files = <String, String>{
      ...layout,
      '$src/testing/jobs/start_jobs_for_test.dart':
          "import '$writer';\n"
          "import '../../tooling/jobs/jobs_builder.dart';\n"
          "export 'jobs_test_clock.dart'\n"
          "    if (dart.library.io) 'package:fiber_app_services/src/tooling/x.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith('$src/testing/jobs/start_jobs_for_test.dart:1: imports $writer,'),
      startsWith(
        '$src/testing/jobs/start_jobs_for_test.dart:2: imports '
        '../../tooling/jobs/jobs_builder.dart,',
      ),
      startsWith(
        '$src/testing/jobs/start_jobs_for_test.dart:3: imports '
        'package:fiber_app_services/src/tooling/x.dart,',
      ),
    ]);
  });

  test('a generated file in lib/gen passes', () {
    // Arrange
    final files = <String, String>{
      ...layout,
      'fiber/services/lib/gen/database/jobs.tables.g.dart': 'class A {}\n',
      'fiber/services/lib/gen/bridge/daemon/battery.g.dart': 'class B {}\n',
      'fiber/services/test/gen/jobs/support/jobs/tasks/scripted_task.g.dart': 'class C {}\n',
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });

  test('a generated file of lib outside lib/gen fails', () {
    // Arrange
    final files = <String, String>{
      ...layout,
      'fiber/services/lib/database/jobs.schema.g.dart': 'const a = 1;\n',
      '$src/device/native/bridge/battery.g.dart': 'class B {}\n',
    };

    // Act
    final findings = run(files);

    // Assert
    expect(
      findings,
      unorderedEquals(<Matcher>[
        startsWith(
          'fiber/services/lib/database/jobs.schema.g.dart: a generated file '
          'outside fiber/services/lib/gen:',
        ),
        startsWith(
          '$src/device/native/bridge/battery.g.dart: a generated file '
          'outside fiber/services/lib/gen:',
        ),
      ]),
    );
  });

  test('an import of the tooling of fiber_app is not the tooling here', () {
    // Arrange
    final files = <String, String>{
      ...layout,
      '$src/device/daemon.dart': "import 'package:fiber_app/src/tooling/format/x.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, isEmpty);
  });
}
