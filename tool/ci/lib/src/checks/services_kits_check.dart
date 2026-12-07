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
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// Checks that no package of the services side declares a kit of the app:
/// `fiber_common_kit`, `fiber_format`, `fiber_measure` or `fiber_money`.
///
/// The kits are packages of the app, which `fiber_app` gives through
/// `format`. A service keeps an amount or a measure in plain values, and
/// the app turns them into `Money` or a measure to write them on screen.
/// The services side is `fiber_services`, the services of the example and
/// every package of `packages/core`, `packages/data` and
/// `packages/services`, with their examples.
///
/// ```dart
/// final check = ServicesKitsCheck(Workspace.load(repository: repository));
/// check.run(repository); // empty while no service declares a kit
/// ```
final class ServicesKitsCheck implements RepositoryCheck {
  /// The packages of the repository.
  final Workspace workspace;

  /// The kits of the app, which the services side never declares.
  static const List<String> kits = <String>[
    'fiber_common_kit',
    'fiber_format',
    'fiber_measure',
    'fiber_money',
  ];

  /// The directories of the services side, relative to the repository root.
  static const List<String> servicesSide = <String>[
    'example/services',
    'fiber/services',
    'packages/core',
    'packages/data',
    'packages/services',
  ];

  /// A check of [workspace].
  const ServicesKitsCheck(this.workspace);

  @override
  String get name => 'The services depend on no kit of the app';

  @override
  List<Finding> run(Repository repository) => <Finding>[
    for (final package in workspace.packages)
      if (_isServicesSide(package))
        for (final pubspec in <Pubspec>[package.pubspec, ?package.example])
          ..._declarations(pubspec),
  ];

  static bool _isServicesSide(Package package) => servicesSide.any(
    (directory) =>
        package.path == directory || package.path.startsWith('$directory/'),
  );

  List<Finding> _declarations(Pubspec pubspec) => <Finding>[
    for (final dependency in pubspec.dependencies)
      if (kits.contains(dependency.name))
        Finding(
          path: '${pubspec.directory}/pubspec.yaml',
          message:
              '${dependency.section.key} declares ${dependency.name}, a kit '
              'of the app: keep the value in plain fields on the services '
              'side, and let the app turn it into the type of the kit.',
        ),
  ];
}
