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

import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/checks/sources_layout_check.dart';
import 'package:caleb_ci/src/repository.dart';

/// Checks the layout of `fiber/services/lib/src`: one folder per family, like
/// `packages/flutter/lib/src` of Flutter, no folder deeper than four levels,
/// and no runtime code that imports the tooling.
///
/// A family says what the code is for: `service` for `@Service`, the scopes
/// and the startup, `device` for the daemon and its native and web sources,
/// `events` for the events between services, `jobs` for the queue,
/// `preferences` for the stored settings, `testing` for the helpers of
/// `lib/testing.dart`, and `tooling` for the builders and
/// the `build` command, which only run at build time. Four levels, such as
/// `tooling/generators/services/models/`, keep every file one glance away.
///
/// Every generated `.g.dart` of `fiber/services/lib` lives in `lib/gen/`:
/// the tables and the histories of the jobs and of the preferences, and the
/// Dart side of the native bridges, one folder per group of native code
/// (`lib/gen/bridge/daemon/`). Code written by hand and code written by
/// a generator never share a folder, so a file of `lib/src` is always one to
/// read and to edit.
///
/// ```dart
/// const check = ServicesSourcesCheck();
/// check.run(repository); // empty while lib/src keeps its families
/// ```
final class ServicesSourcesCheck extends SourcesLayoutCheck {
  /// The services sources check.
  const ServicesSourcesCheck();

  /// The folder of the library of fiber_app_services, relative to the
  /// repository root.
  static const String library = 'fiber/services/lib';

  /// The folder of every generated file of [library].
  static const String generated = '$library/gen';

  @override
  String get name => 'fiber_app_services keeps lib/src by family';

  @override
  String get package => 'fiber_app_services';

  @override
  String get sources => 'fiber/services/lib/src';

  @override
  List<String> get families => const <String>[
    'device',
    'diagnostics',
    'events',
    'jobs',
    'permissions',
    'preferences',
    'service',
    'testing',
    'tooling',
  ];

  @override
  String get deepExample => 'tooling/generators/services/models/';

  @override
  List<Finding> run(Repository repository) => <Finding>[
    ...super.run(repository),
    for (final path in repository.files())
      if (path.startsWith('$library/') && path.endsWith('.g.dart') && !path.startsWith('$generated/'))
        Finding(
          path: path,
          message:
              'a generated file outside $generated: write it there, with the '
              'option output of its builder or the path of its generator.',
        ),
  ];
}
