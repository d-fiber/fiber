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

/// Checks that only `fiber_service_core` declares `fiber_daemon`, besides
/// the example of daemon itself.
///
/// The device is read in one place: a service reaches it through the
/// `daemon` getter of `ServiceImpl`, and logan, analytika and jobs get what
/// they need of it through an interface they own, which service_core fills
/// from daemon when the services start. A package that declared daemon
/// directly would read the device behind the back of the services, and a
/// package of `core/` or `data/` would point an arrow back up to
/// `services/`.
///
/// ```dart
/// final check = DaemonDependentsCheck(Workspace.load(repository: repository));
/// check.run(repository); // empty while only service_core declares daemon
/// ```
final class DaemonDependentsCheck implements RepositoryCheck {
  /// The packages of the repository.
  final Workspace workspace;

  /// The package that reads the device.
  static const String daemon = 'fiber_daemon';

  /// The only packages that may declare [daemon].
  static const List<String> dependents = <String>['fiber_service_core'];

  /// A check of [workspace].
  const DaemonDependentsCheck(this.workspace);

  @override
  String get name => 'Only service_core depends on daemon';

  @override
  List<Finding> run(Repository repository) => <Finding>[
    for (final package in workspace.packages)
      if (package.name != daemon && !dependents.contains(package.name))
        for (final pubspec in <Pubspec>[package.pubspec, ?package.example])
          ..._declarations(pubspec),
  ];

  List<Finding> _declarations(Pubspec pubspec) => <Finding>[
    for (final dependency in pubspec.dependencies)
      if (dependency.name == daemon)
        Finding(
          path: '${pubspec.directory}/pubspec.yaml',
          message:
              '${dependency.section.key} declares $daemon, which only '
              '${dependents.join(', ')} declares: take what the device '
              'tells through an interface of this package, which '
              'service_core fills from daemon.',
        ),
  ];
}
