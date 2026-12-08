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

/// Checks that the dependencies point one way: the services build on
/// `packages/database` and `packages/core`, and the app keeps out of what
/// only the services use.
///
/// A package of `packages/core`, `packages/database` or `packages/shared`, or
/// its example, declares no package of `packages/services` nor
/// `fiber_services`, which holds the services, the jobs and the
/// preferences. `fiber_app` and the
/// packages nested in `fiber/app`, with their examples, declare none of
/// [servicesOnly]: the `@Json` models live in the services of a project, so
/// `fiber_json` is theirs alone.
///
/// ```dart
/// final check = LayersCheck(Workspace.load(repository: repository));
/// check.run(repository); // empty while every dependency points the right way
/// ```
final class LayersCheck implements RepositoryCheck {
  /// The packages of the repository.
  final Workspace workspace;

  /// The folders below the services, relative to the repository root:
  /// the building blocks, the database and the shared features, which the
  /// services build on.
  static const List<String> belowServices = <String>[
    'packages/core',
    'packages/database',
    'packages/shared',
  ];

  /// The folders of the services, relative to the repository root.
  static const List<String> services = <String>[
    'packages/services',
    'fiber/services',
  ];

  /// The folder of `fiber_app` and of the packages nested in it.
  static const String app = 'fiber/app';

  /// The packages that only the services use, which the app never declares.
  static const List<String> servicesOnly = <String>['fiber_json'];

  /// A check of [workspace].
  const LayersCheck(this.workspace);

  @override
  String get name => 'The dependencies point from the services down';

  @override
  List<Finding> run(Repository repository) {
    final servicesPackages = <String>[
      for (final package in workspace.packages)
        if (services.any((folder) => _isIn(package: package, folder: folder)))
          package.name,
    ];
    return <Finding>[
      for (final package in workspace.packages)
        for (final pubspec in <Pubspec>[package.pubspec, ?package.example])
          if (belowServices.any(
            (folder) => _isIn(package: package, folder: folder),
          ))
            ..._declarations(
              pubspec: pubspec,
              forbidden: servicesPackages,
              reason:
                  'a package of the services: the services build on core '
                  'and the database, never the other way.',
            )
          else if (_isIn(package: package, folder: app))
            ..._declarations(
              pubspec: pubspec,
              forbidden: servicesOnly,
              reason:
                  'which only the services use: the @Json models live in the '
                  'services, and the app gets them from there.',
            ),
    ];
  }

  static bool _isIn({required Package package, required String folder}) =>
      package.path == folder || package.path.startsWith('$folder/');

  static List<Finding> _declarations({
    required Pubspec pubspec,
    required List<String> forbidden,
    required String reason,
  }) => <Finding>[
    for (final dependency in pubspec.dependencies)
      if (forbidden.contains(dependency.name))
        Finding(
          path: '${pubspec.directory}/pubspec.yaml',
          message:
              '${dependency.section.key} declares ${dependency.name}, '
              '$reason',
        ),
  ];
}
