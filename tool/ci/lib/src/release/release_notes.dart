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

import 'package:caleb_ci/src/release/changelog.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// The notes of a release, made of the changelog section of each released
/// package for the released version.
sealed class ReleaseNotes {
  const ReleaseNotes();

  /// The notes of [version] for [packages], read from their `CHANGELOG.md`
  /// in [repository].
  ///
  /// The notes are complete when every package has a section for [version]
  /// that is not empty.
  factory ReleaseNotes.collect({
    required Repository repository,
    required List<Package> packages,
    required String version,
  }) {
    final sections = <String>[];
    final missing = <String>[];
    for (final package in packages) {
      final path = '${package.path}/CHANGELOG.md';
      final section = repository.isFile(path)
          ? Changelog(repository.read(path)).section(version)
          : null;
      if (section == null || section.isEmpty) {
        missing.add(path);
      } else {
        sections.add('## ${package.name}\n\n$section');
      }
    }
    if (missing.isNotEmpty) return MissingReleaseNotes(missing);
    return CompleteReleaseNotes(sections.join('\n\n'));
  }
}

/// Notes with a section for every released package.
final class CompleteReleaseNotes extends ReleaseNotes {
  /// The notes in Markdown, one `## <package>` heading per package.
  final String markdown;

  /// The notes written as [markdown].
  const CompleteReleaseNotes(this.markdown);
}

/// Notes that cannot be written because a changelog has no section for the
/// version.
final class MissingReleaseNotes extends ReleaseNotes {
  /// The changelogs without a section for the version, relative to the
  /// repository root.
  final List<String> changelogPaths;

  /// The notes whose [changelogPaths] lack the section.
  const MissingReleaseNotes(this.changelogPaths);
}
