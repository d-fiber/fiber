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

/// Checks that the backend keeps its three packages apart: `fiber_backend`
/// never declares `fiber_backend_services`, `fiber_backend_services` never
/// declares `fiber_backend`, and `fiber_backend_engine` declares no package
/// of `services/` or `targets/`.
///
/// The server of `fiber_backend` reads the services of a project only
/// through the `ServerServices` of `fiber_backend_engine`, and the
/// generated code of the project hands it the implementation of
/// `fiber_backend_services`. Either side then changes, and is released,
/// without the other. The rule covers every section, the dev dependencies
/// included, and the examples of each package.
///
/// ```dart
/// final check = BackendSidesCheck(Workspace.load(repository: repository));
/// check.run(repository); // empty while the three stay apart
/// ```
final class BackendSidesCheck implements RepositoryCheck {
  /// The packages of the repository.
  final Workspace workspace;

  /// The routes and the server.
  static const String backend = 'fiber_backend';

  /// The services and their capabilities.
  static const String services = 'fiber_backend_services';

  /// The engine and the types both share.
  static const String engine = 'fiber_backend_engine';

  /// A check of [workspace].
  const BackendSidesCheck(this.workspace);

  @override
  String get name => 'fiber_backend and fiber_backend_services stay apart';

  @override
  List<Finding> run(Repository repository) {
    final sides = <String>{
      for (final package in workspace.packages)
        if (package.path.startsWith('services/') || package.path.startsWith('targets/')) package.name,
    };
    return <Finding>[
      for (final package in workspace.packages)
        for (final pubspec in <Pubspec>[package.pubspec, ?package.example])
          for (final dependency in pubspec.dependencies)
            if (dependency.section != DependencySection.overrides)
              ?_finding(package: package, pubspec: pubspec, dependency: dependency, sides: sides),
    ];
  }

  /// The finding of [dependency], declared by [pubspec] of [package], or
  /// null when it keeps the sides apart.
  static Finding? _finding({
    required Package package,
    required Pubspec pubspec,
    required Dependency dependency,
    required Set<String> sides,
  }) {
    final path = '${pubspec.directory}/pubspec.yaml';
    final section = dependency.section.key;
    if (package.name == backend && dependency.name == services) {
      return Finding(
        path: path,
        message:
            '$section declares $services: the server reads the services through the ServerServices '
            'of $engine, and the generated code of the project hands it their implementation.',
      );
    }
    if (package.name == services && dependency.name == backend) {
      return Finding(
        path: path,
        message: '$section declares $backend: the services take what they share with the server from $engine.',
      );
    }
    if (package.name == engine && sides.contains(dependency.name)) {
      return Finding(
        path: path,
        message:
            '$section declares ${dependency.name}, from services/ or targets/: $engine is what both '
            'sides build on, so it depends on neither.',
      );
    }
    return null;
  }
}
