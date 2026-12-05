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

import 'package:caleb_ci/src/release/release_notes.dart';
import 'package:caleb_ci/src/release/release_tag.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// What the release workflow does with the shared version of the released
/// packages.
enum ReleaseAction {
  /// The version changed: tag it and create its GitHub Release.
  release('release'),

  /// The version did not change: nothing to do.
  unchanged('version unchanged'),

  /// The tag of the version already exists: it was released before.
  alreadyTagged('tag already exists'),

  /// The version changed but a changelog has no section for it: the release
  /// would lack notes, so the workflow fails.
  missingNotes('a CHANGELOG.md has no section for the new version'),

  /// The released packages do not have the same version: one tag cannot name
  /// both, so the workflow fails.
  versionMismatch('the released packages have different versions');

  /// The action in words, printed in the log.
  final String label;

  const ReleaseAction(this.label);
}

/// The version of one released package, in the pushed commit and before it.
final class PackageVersion {
  /// The package.
  final Package package;

  /// The version in the pushed commit, or null when the pubspec has none.
  final String? version;

  /// The version in the commit before the push, or null when the package or
  /// its version did not exist then.
  final String? previousVersion;

  /// The [version] of [package], which was [previousVersion] before.
  const PackageVersion({
    required this.package,
    required this.version,
    this.previousVersion,
  });

  /// The line printed in the log for this package.
  String get description =>
      '${package.name}: ${previousVersion ?? 'none'} to ${version ?? 'none'}.';
}

/// The decision of the release workflow for one push: one tag and one GitHub
/// Release for every released package, or nothing.
final class ReleasePlan {
  /// What to do.
  final ReleaseAction action;

  /// The released packages with their versions.
  final List<PackageVersion> packages;

  /// The version shared by every package, or null when they differ.
  final String? version;

  /// The notes of the release, or null when the version did not change.
  final ReleaseNotes? notes;

  /// The plan to apply [action] to [packages].
  const ReleasePlan({
    required this.action,
    required this.packages,
    this.version,
    this.notes,
  });

  /// The tag of [version], or null when the packages have different
  /// versions.
  ReleaseTag? get tag {
    final shared = version;
    return shared == null ? null : ReleaseTag.of(shared);
  }

  /// The lines printed in the log: one per package, then the decision.
  List<String> get descriptions => <String>[
    for (final package in packages) package.description,
    '${tag?.name ?? 'No tag'}: ${action.label}.',
  ];
}

/// Decides whether a push releases the shared version of `fiber_app`,
/// `fiber_services` and `fiber_cli`.
final class ReleasePlanner {
  /// The packages released together under one tag: the two umbrella
  /// packages, and the `fiber` command, which creates projects on the tag
  /// of its own version.
  static const List<String> releasedPackages = <String>[
    'fiber_app',
    'fiber_services',
    'fiber_cli',
  ];

  /// The git working tree, to read the previous pubspecs and the tags.
  final Repository repository;

  /// The packages.
  final Workspace workspace;

  /// A planner over [repository] and its [workspace].
  const ReleasePlanner({required this.repository, required this.workspace});

  /// The plan for [packageNames], compared with the commit [base].
  ///
  /// Throws an [ArgumentError] when a name is not a package of the
  /// repository.
  ReleasePlan plan({
    required String base,
    List<String> packageNames = releasedPackages,
  }) {
    final packages = <PackageVersion>[
      for (final name in packageNames)
        _versionOf(package: _packageNamed(name), base: base),
    ];
    final versions = packages.map((package) => package.version).toSet();
    final version = versions.length == 1 ? versions.single : null;
    if (version == null) {
      return ReleasePlan(
        action: ReleaseAction.versionMismatch,
        packages: packages,
      );
    }
    if (packages.every((package) => package.previousVersion == version)) {
      return ReleasePlan(
        action: ReleaseAction.unchanged,
        packages: packages,
        version: version,
      );
    }
    if (repository.hasTag(ReleaseTag.of(version).name)) {
      return ReleasePlan(
        action: ReleaseAction.alreadyTagged,
        packages: packages,
        version: version,
      );
    }
    final notes = ReleaseNotes.collect(
      repository: repository,
      packages: <Package>[for (final package in packages) package.package],
      version: version,
    );
    return ReleasePlan(
      action: switch (notes) {
        CompleteReleaseNotes() => ReleaseAction.release,
        MissingReleaseNotes() => ReleaseAction.missingNotes,
      },
      packages: packages,
      version: version,
      notes: notes,
    );
  }

  Package _packageNamed(String name) {
    final package = workspace.named(name);
    if (package == null) {
      throw ArgumentError.value(name, 'packageNames', 'Unknown package');
    }
    return package;
  }

  PackageVersion _versionOf({required Package package, required String base}) {
    final previousSource = repository.readAt(
      revision: base,
      relativePath: '${package.path}/pubspec.yaml',
    );
    return PackageVersion(
      package: package,
      version: package.pubspec.version,
      previousVersion: previousSource == null
          ? null
          : Pubspec.parse(
              directory: package.path,
              source: previousSource,
            ).version,
    );
  }
}
