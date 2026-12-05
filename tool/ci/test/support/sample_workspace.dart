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

import 'package:caleb_ci/src/workspace/workspace.dart';

import 'fixture_repository.dart';

/// The files of a small repository shaped like this one.
///
/// - `packages/core`: pure Dart, tested with `package:test`;
/// - `packages/widgets`: Flutter, depends on `core`, its example uses
///   build_runner;
/// - `packages/shell`: pure Dart, whose example depends on `widgets`;
/// - `packages/sensor`: a Flutter plugin for Android and Linux, with Kotlin
///   tests and an example with integration tests;
/// - `packages/lonely`: depends on nothing and nothing depends on it.
const Map<String, String> sampleFiles = <String, String>{
  'README.md': '# Sample\n',
  'analysis_options.yaml': 'linter:\n  rules: {}\n',
  'packages/core/pubspec.yaml':
      'name: core\nversion: 1.0.0\ndev_dependencies:\n  test: ^1.26.0\n',
  'packages/core/lib/core.dart': 'const int core = 1;\n',
  'packages/core/test/core_test.dart': 'void main() {}\n',
  'packages/core/README.md': '# core\n',
  'packages/widgets/pubspec.yaml':
      'name: widgets\nversion: 1.0.0\ndependencies:\n  flutter:\n    sdk: flutter\n'
      '  core:\n    path: ../core\ndev_dependencies:\n  flutter_test:\n'
      '    sdk: flutter\n',
  'packages/widgets/lib/widgets.dart': 'const int widgets = 1;\n',
  'packages/widgets/test/widgets_test.dart': 'void main() {}\n',
  'packages/widgets/example/pubspec.yaml':
      'name: widgets_example\ndependencies:\n  flutter:\n    sdk: flutter\n'
      '  widgets:\n    path: ../\ndev_dependencies:\n  build_runner: ^2.16.2\n'
      '  flutter_test:\n    sdk: flutter\n',
  'packages/widgets/example/lib/main.dart': 'void main() {}\n',
  'packages/shell/pubspec.yaml': 'name: shell\nversion: 1.0.0\n',
  'packages/shell/lib/shell.dart': 'const int shell = 1;\n',
  'packages/shell/example/pubspec.yaml': 'name: shell_example\ndependencies:\n  widgets:\n    path: ../../widgets\n',
  'packages/shell/example/bin/main.dart': 'void main() {}\n',
  'packages/sensor/pubspec.yaml':
      'name: sensor\nversion: 1.0.0\ndependencies:\n  flutter:\n'
      '    sdk: flutter\nflutter:\n  plugin:\n    platforms:\n      android:\n'
      '        package: dev.sensor\n        pluginClass: SensorPlugin\n'
      '      linux:\n        pluginClass: SensorPlugin\n'
      'hooks:\n  user_defines:\n    sqlite3:\n      source: sqlite3mc\n',
  'packages/sensor/lib/sensor.dart': 'const int sensor = 1;\n',
  'packages/sensor/android/src/test/kotlin/SensorTest.kt': 'class SensorTest\n',
  'packages/sensor/android/src/main/kotlin/Sensor.kt': 'class Sensor\n',
  'packages/sensor/example/pubspec.yaml':
      'name: sensor_example\ndependencies:\n  flutter:\n    sdk: flutter\n'
      '  sensor:\n    path: ../\n',
  'packages/sensor/example/android/build.gradle.kts': 'plugins {}\n',
  'packages/sensor/example/linux/CMakeLists.txt': 'project(runner)\n',
  'packages/sensor/example/integration_test/app_test.dart': 'void main() {}\n',
  'packages/lonely/pubspec.yaml': 'name: lonely\nversion: 1.0.0\n',
  'packages/lonely/lib/lonely.dart': 'const int lonely = 1;\n',
  'tool/ci/pubspec.yaml': 'name: caleb_ci\n',
};

/// The workspace of a fresh repository holding [sampleFiles].
Workspace sampleWorkspace() => Workspace.load(
  repository: FixtureRepository.create(sampleFiles).repository,
);
