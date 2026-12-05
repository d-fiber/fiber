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
import 'package:caleb_ci/src/release/release_plan.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// Checks that the packages released together have the same `version`.
///
/// `fiber_app` and `fiber_services` share their inner packages through
/// relative path dependencies, so an app that depends on both through git
/// must use one ref for both. The repository has one tag `v<version>` for
/// both packages, which only works when their versions are equal.
/// `fiber_cli` shares the version too: `fiber create` writes projects that
/// depend on the tag of its own version, which must exist.
final class SharedVersionCheck implements RepositoryCheck {
  /// The packages of the repository.
  final Workspace workspace;

  /// The names of the packages that must share their version.
  final List<String> packageNames;

  /// A check of the packages named [packageNames] in [workspace].
  const SharedVersionCheck({
    required this.workspace,
    this.packageNames = ReleasePlanner.releasedPackages,
  });

  @override
  String get name => 'Released packages share one version';

  @override
  List<Finding> run(Repository repository) {
    final packages = <Package>[
      for (final name in packageNames) ?workspace.named(name),
    ];
    if (packages.isEmpty) return const <Finding>[];
    final reference = packages.first;
    return <Finding>[
      for (final package in packages.skip(1))
        if (package.pubspec.version != reference.pubspec.version)
          Finding(
            path: '${package.path}/pubspec.yaml',
            message:
                '${package.name} has the version '
                '${package.pubspec.version ?? 'none'} but '
                '${reference.name} has the version '
                '${reference.pubspec.version ?? 'none'}: both are released '
                'under one tag, so they must have the same version.',
          ),
    ];
  }
}
