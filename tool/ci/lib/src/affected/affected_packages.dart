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

import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:path/path.dart' as p;

/// Why a package is tested in a run.
enum AffectedReason {
  /// A file of the package other than its documentation changed.
  changed('changed'),

  /// The package depends, directly or not, on a package that changed.
  dependency('depends on a changed package'),

  /// Only the documentation of the package changed (Markdown, license).
  documentation('documentation only'),

  /// Every package is tested: manual run, weekly run, or a change in the CI
  /// or in the lint rules shared by every package.
  fullRun('full run');

  /// The words shown in the summary of the run.
  final String label;

  const AffectedReason(this.label);
}

/// A package to test, and why.
final class AffectedPackage {
  /// The package to test.
  final Package package;

  /// Why it is tested.
  final AffectedReason reason;

  /// The changed package it depends on, set only when [reason] is
  /// [AffectedReason.dependency].
  final Package? origin;

  /// The [package] to test for [reason].
  const AffectedPackage({required this.package, required this.reason, this.origin});

  /// The reason in words, with the package it depends on.
  String get description => origin == null ? reason.label : '${reason.label} (${origin!.name})';
}

/// The packages a run tests.
final class AffectedPackages {
  /// The packages to test, sorted by path.
  final List<AffectedPackage> packages;

  /// The files that changed, empty for a full run asked by hand.
  final List<String> changedFiles;

  /// Why every package is tested, or null when only some are.
  final String? fullRunCause;

  /// The [packages] a run tests, for the [changedFiles].
  const AffectedPackages({required this.packages, required this.changedFiles, this.fullRunCause});

  /// Whether every package is tested.
  bool get isFullRun => fullRunCause != null;
}

/// Finds the packages a change touches, and the packages that depend on them.
///
/// A change in a package tests the package and every package that depends on
/// it through `path:`, directly or through other packages, since a change in
/// `analytika_foundation` can break `analytika_services`, `fiber_services` or `fiber_app`. A
/// change in [globalTriggers] (the CI itself, or the lint rules every package
/// includes) tests everything. A change limited to the documentation of a package
/// tests only that package. A file of the root of a pub workspace, such as
/// `fiber/forge/pubspec.lock`, tests every member of that workspace. Any
/// other file outside every package, like the root README, tests nothing.
///
/// ```dart
/// final detector = AffectedDetector(workspace);
/// detector.detect(<String>['packages/shared/analytika/foundation/lib/analytika_foundation.dart']);
/// ```
final class AffectedDetector {
  /// The paths whose change tests every package: a directory when it ends
  /// with a slash, a file otherwise.
  static const List<String> globalTriggers = <String>[
    '.github/',
    'tool/ci/',
    'analysis_options.yaml',
    'all_lint_rules.yaml',
  ];

  /// The packages and their dependencies.
  final Workspace workspace;

  /// A detector over the packages of [workspace].
  const AffectedDetector(this.workspace);

  /// The packages to test when [changedFiles] changed.
  AffectedPackages detect(List<String> changedFiles) {
    for (final file in changedFiles) {
      final trigger = _globalTrigger(file);
      if (trigger != null) {
        return all(cause: '$file changed', changedFiles: changedFiles);
      }
    }
    final changed = <Package>{};
    final documented = <Package>{};
    for (final file in changedFiles) {
      final owner = workspace.ownerOf(file);
      if (owner == null) {
        if (!_isDocumentation(file)) changed.addAll(workspace.workspaceMembersOf(file));
        continue;
      }
      if (_isDocumentation(file)) {
        documented.add(owner);
      } else {
        changed.add(owner);
      }
    }
    final dependents = workspace.dependentsOf(changed);
    final affected = <AffectedPackage>[
      for (final package in workspace.packages)
        if (changed.contains(package))
          AffectedPackage(package: package, reason: AffectedReason.changed)
        else if (dependents.containsKey(package))
          AffectedPackage(package: package, reason: AffectedReason.dependency, origin: dependents[package])
        else if (documented.contains(package))
          AffectedPackage(package: package, reason: AffectedReason.documentation),
    ];
    return AffectedPackages(packages: affected, changedFiles: changedFiles);
  }

  /// Every package, tested for [cause].
  AffectedPackages all({required String cause, List<String> changedFiles = const <String>[]}) => AffectedPackages(
    packages: <AffectedPackage>[
      for (final package in workspace.packages) AffectedPackage(package: package, reason: AffectedReason.fullRun),
    ],
    changedFiles: changedFiles,
    fullRunCause: cause,
  );

  String? _globalTrigger(String file) {
    for (final trigger in globalTriggers) {
      final isMatching = trigger.endsWith('/') ? file.startsWith(trigger) : file == trigger;
      if (isMatching) return trigger;
    }
    return null;
  }

  static bool _isDocumentation(String file) {
    final name = p.posix.basename(file);
    return name.endsWith('.md') || name == 'LICENSE';
  }
}
