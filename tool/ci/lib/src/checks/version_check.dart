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
import 'package:caleb_ci/src/release/changelog.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// Checks that the `version` of every package matches the first `## x.y.z`
/// heading of its `CHANGELOG.md`.
///
/// A version raised without its changelog entry, or an entry written for a
/// version never set, gives a release whose notes are wrong. The release of
/// `fiber_app` and `fiber_services` takes its notes from that heading.
final class VersionCheck implements RepositoryCheck {
  /// The packages to check.
  final Workspace workspace;

  /// A check of the packages of [workspace].
  const VersionCheck(this.workspace);

  @override
  String get name => 'Version matches the changelog';

  @override
  List<Finding> run(Repository repository) {
    final findings = <Finding>[];
    for (final package in workspace.packages) {
      final version = package.pubspec.version;
      if (version == null) continue;
      final changelogPath = '${package.path}/CHANGELOG.md';
      if (!repository.isFile(changelogPath)) {
        findings.add(
          Finding(
            path: '${package.path}/pubspec.yaml',
            message:
                '${package.name} has the version $version but no '
                'CHANGELOG.md.',
          ),
        );
        continue;
      }
      findings.addAll(
        check(
          packageName: package.name,
          version: version,
          changelogPath: changelogPath,
          changelog: Changelog(repository.read(changelogPath)),
        ),
      );
    }
    return findings;
  }

  /// The findings of the package [packageName] at [version], whose changelog
  /// at [changelogPath] is [changelog].
  List<Finding> check({
    required String packageName,
    required String version,
    required String changelogPath,
    required Changelog changelog,
  }) {
    final heading = changelog.latestHeading;
    if (heading == null) {
      return <Finding>[
        Finding(
          path: changelogPath,
          message: 'no "## $version" heading for the version of $packageName.',
        ),
      ];
    }
    if (heading.version != version) {
      return <Finding>[
        Finding(
          path: changelogPath,
          line: heading.line,
          message:
              'the first heading is ${heading.version} but pubspec.yaml of '
              '$packageName has the version $version.',
        ),
      ];
    }
    return const <Finding>[];
  }
}
