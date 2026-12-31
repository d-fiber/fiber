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

/// Checks that the app keeps out of what only the services use.
///
/// `fiber_app` and the packages nested in `targets/app`, with their examples,
/// declare none of [servicesOnly]: the `@Json` models live in the services
/// of a project, so `fiber_json` is theirs alone.
///
/// ```dart
/// final check = LayersCheck(Workspace.load(repository: repository));
/// check.run(repository); // empty while the app declares no fiber_json
/// ```
final class LayersCheck implements RepositoryCheck {
  /// The packages of the repository.
  final Workspace workspace;

  /// The folder of `fiber_app` and of the packages nested in it.
  static const String app = 'targets/app';

  /// The packages that only the services use, which the app never declares.
  static const List<String> servicesOnly = <String>['fiber_json'];

  /// A check of [workspace].
  const LayersCheck(this.workspace);

  @override
  String get name => 'The app keeps out of what only the services use';

  @override
  List<Finding> run(Repository repository) => <Finding>[
    for (final package in workspace.packages)
      if (_isInApp(package))
        for (final pubspec in <Pubspec>[package.pubspec, ?package.example]) ..._declarations(pubspec),
  ];

  static bool _isInApp(Package package) => package.path == app || package.path.startsWith('$app/');

  static List<Finding> _declarations(Pubspec pubspec) => <Finding>[
    for (final dependency in pubspec.dependencies)
      if (servicesOnly.contains(dependency.name))
        Finding(
          path: '${pubspec.directory}/pubspec.yaml',
          message:
              '${dependency.section.key} declares ${dependency.name}, which '
              'only the services use: the @Json models live in the '
              'services, and the app gets them from there.',
        ),
  ];
}
