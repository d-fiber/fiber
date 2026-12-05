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

import 'package:caleb_ci/src/release/git_dependency.dart';
import 'package:caleb_ci/src/release/release_tag.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';

/// A reason pub.dev refuses a package.
enum PublishBlockerKind {
  /// `publish_to: none` keeps the package off every package server.
  privatePackage,

  /// A dependency through `path:`, which exists only in this repository.
  pathDependency,

  /// A dependency through `git:`, which pub.dev does not accept.
  gitDependency,

  /// The version of the tag differs from the version of the pubspec.
  versionMismatch,
}

/// One reason pub.dev refuses a package, with its detail.
final class PublishBlocker {
  /// The kind of reason.
  final PublishBlockerKind kind;

  /// The field or the dependency at fault, in words.
  final String detail;

  /// A blocker of [kind], described by [detail].
  const PublishBlocker({required this.kind, required this.detail});
}

/// Whether a package can be published on pub.dev, and why not.
///
/// pub.dev accepts only a package whose dependencies all come from pub.dev
/// (or an SDK) and whose pubspec allows publishing. `fiber_app` and
/// `fiber_services` depend on the other packages of the repository through
/// `path:`, so until each of them is on pub.dev the apps use the git tag
/// instead.
///
/// ```dart
/// final readiness = PublishReadiness.of(pubspec, tagVersion: '1.0.1');
/// readiness.isReady; // false while a path dependency remains
/// ```
final class PublishReadiness {
  /// The package.
  final Pubspec pubspec;

  /// The reasons pub.dev refuses it, empty when it accepts it.
  final List<PublishBlocker> blockers;

  /// The readiness of [pubspec] with its [blockers].
  const PublishReadiness({required this.pubspec, required this.blockers});

  /// The readiness of [pubspec], released under a tag of [tagVersion].
  factory PublishReadiness.of({required Pubspec pubspec, String? tagVersion}) {
    final blockers = <PublishBlocker>[
      if (tagVersion != null && tagVersion != pubspec.version)
        PublishBlocker(
          kind: PublishBlockerKind.versionMismatch,
          detail:
              'the tag names $tagVersion but pubspec.yaml has the version '
              '${pubspec.version}',
        ),
      if (pubspec.isPrivate)
        const PublishBlocker(
          kind: PublishBlockerKind.privatePackage,
          detail: 'pubspec.yaml has publish_to: none',
        ),
      for (final dependency in pubspec.dependencies)
        if (dependency.section != DependencySection.overrides &&
            dependency.source == DependencySource.path)
          PublishBlocker(
            kind: PublishBlockerKind.pathDependency,
            detail:
                '${dependency.name} comes from path: ${dependency.path} '
                '(${dependency.section.key})',
          )
        else if (dependency.section != DependencySection.overrides &&
            dependency.source == DependencySource.git)
          PublishBlocker(
            kind: PublishBlockerKind.gitDependency,
            detail:
                '${dependency.name} comes from git '
                '(${dependency.section.key})',
          ),
    ];
    return PublishReadiness(pubspec: pubspec, blockers: blockers);
  }

  /// Whether nothing stops the publication.
  bool get isReady => blockers.isEmpty;

  /// The explanation printed when the package cannot be published, for a
  /// reader who does not know pub.dev.
  String explanation() {
    final name = pubspec.name;
    final version = pubspec.version ?? 'unknown';
    final tag = ReleaseTag.of(version);
    final buffer = StringBuffer()
      ..writeln('$name $version cannot be published on pub.dev yet:');
    for (final blocker in blockers) {
      buffer.writeln('- ${blocker.detail}.');
    }
    buffer
      ..writeln()
      ..writeln(
        'pub.dev only accepts a package whose dependencies all come from '
        'pub.dev, because a path or git dependency does not exist on the '
        'machine of the person who installs it.',
      )
      ..writeln()
      ..writeln(
        'This is expected while the packages of this repository depend on '
        'each other through path. The git tag ${tag.name} and its GitHub '
        'Release already exist, so an app can use this version now as a git '
        'dependency, with the same ref for fiber_app and fiber_services:',
      )
      ..writeln();
    GitDependency(
      name: name,
      directory: pubspec.directory,
      tag: tag,
    ).lines('  ').forEach(buffer.writeln);
    buffer
      ..writeln()
      ..writeln(
        'To publish on pub.dev later: publish every path dependency on '
        'pub.dev first, replace each path: by a version constraint, remove '
        'publish_to: none, then push the tag again or run the publish '
        'workflow on the tag.',
      );
    return buffer.toString();
  }
}
