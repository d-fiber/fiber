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

/// The files of a repository with the two umbrella packages and an
/// example shaped like an app built on Fiber, outside `packages/`.
///
/// - `fiber_app` and `fiber_services`: the umbrella packages, on Flutter;
/// - `example/services`: depends on `fiber_services` alone, with its
///   generated `lib/gen/services.g.dart` and its tests;
/// - `example/app`: depends on `fiber_app` and `../services`, with the CSV
///   of its strings, its generated assets and its tests.
const Map<String, String> sampleFiberProjectFiles = <String, String>{
  'fiber_app/pubspec.yaml':
      'name: fiber_app\nversion: 1.0.0\ndependencies:\n  flutter:\n'
      '    sdk: flutter\n  flutter_test:\n    sdk: flutter\n',
  'fiber_app/lib/fiber_app.dart': 'library;\n',
  'fiber_services/pubspec.yaml':
      'name: fiber_services\nversion: 1.0.0\ndependencies:\n  flutter:\n'
      '    sdk: flutter\n  flutter_test:\n    sdk: flutter\n',
  'fiber_services/lib/fiber_services.dart': 'library;\n',
  'example/services/pubspec.yaml':
      'name: services\npublish_to: none\ndependencies:\n  fiber_services:\n'
      '    path: ../../fiber_services\n'
      'hooks:\n  user_defines:\n    sqlite3:\n      source: sqlite3mc\n',
  'example/services/lib/services.dart': 'library;\n',
  'example/services/lib/gen/services.g.dart': 'library;\n',
  'example/services/test/services_test.dart': 'void main() {}\n',
  'example/app/pubspec.yaml':
      'name: app\npublish_to: none\ndependencies:\n  fiber_app:\n'
      '    path: ../../fiber_app\n  flutter:\n    sdk: flutter\n'
      '  services:\n    path: ../services\n',
  'example/app/lib/src/common/strings/strings.csv':
      'group;id;en\napp;title;Tasks\n',
  'example/app/lib/main.dart': 'void main() {}\n',
  'example/app/lib/gen/assets.g.dart': 'library;\n',
  'example/app/test/app_test.dart': 'void main() {}\n',
  'example/README.md': '# Example\n',
};

/// The workspace of a fresh repository holding [sampleFiberProjectFiles].
Workspace sampleFiberProject() => Workspace.load(
  repository: FixtureRepository.create(sampleFiberProjectFiles).repository,
);
