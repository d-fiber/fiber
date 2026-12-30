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

import 'package:caleb_ci/src/checks/sources_layout_check.dart';

/// Checks the layout of `fiber/app/lib/src`: one folder per family, like
/// `packages/flutter/lib/src` of Flutter, no folder deeper than four levels,
/// and no runtime code that imports the tooling.
///
/// A family is what a reader looks for first: `state` for provider, `values`
/// for format, measure and money, `widgets` for the unstyled widgets the
/// generated ones of an app build on, `theme` for the theme and its tokens,
/// `platform` for the platform and the screen of the device, `libraries` for
/// what the family libraries share, `tooling` for what only runs at build
/// time, such as the builder of the routes and the commands of the assets.
/// Four levels, such as `navigation/router/intents/navigation_intents/`, keep
/// every file one glance away.
///
/// ```dart
/// const check = AppSourcesCheck();
/// check.run(repository); // empty while lib/src keeps its families
/// ```
final class AppSourcesCheck extends SourcesLayoutCheck {
  /// The app sources check.
  const AppSourcesCheck();

  @override
  String get name => 'fiber_app keeps lib/src by family';

  @override
  String get package => 'fiber_app';

  @override
  String get sources => 'fiber/app/lib/src';

  @override
  List<String> get families => const <String>[
    'app',
    'flutter',
    'libraries',
    'media',
    'navigation',
    'platform',
    'state',
    'testing',
    'theme',
    'tooling',
    'values',
    'widgets',
  ];

  @override
  List<String> get rootFiles => const <String>['run_app.dart'];

  @override
  String get deepExample => 'navigation/router/intents/navigation_intents/';
}
