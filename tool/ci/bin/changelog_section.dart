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

import 'dart:io';

import 'package:args/args.dart';
import 'package:caleb_ci/src/release/release_notes.dart';
import 'package:caleb_ci/src/release/release_plan.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// Prints the notes of a release: the section of the version in the
/// CHANGELOG.md of each released package, under a `## <package>` heading.
///
/// The release workflow uses them as the notes of the GitHub Release of the
/// tag `v<version>`. Exits with 1 when a changelog has no section for the
/// version.
///
/// ```sh
/// dart run bin/changelog_section.dart --version 1.0.1
/// ```
void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('version', mandatory: true, help: 'The version.')
    ..addMultiOption(
      'packages',
      defaultsTo: ReleasePlanner.releasedPackages,
      help: 'The packages released together.',
    );
  final options = parser.parse(arguments);
  final repository = Repository.locate();
  final workspace = Workspace.load(repository: repository);
  final packages = <Package>[];
  for (final name in options.multiOption('packages')) {
    final package = workspace.named(name);
    if (package == null) {
      stderr.writeln('No package named $name.');
      exitCode = 1;
      return;
    }
    packages.add(package);
  }
  final version = options.option('version')!;
  final notes = ReleaseNotes.collect(
    repository: repository,
    packages: packages,
    version: version,
  );
  switch (notes) {
    case CompleteReleaseNotes(:final markdown):
      stdout.writeln(markdown);
    case MissingReleaseNotes(:final changelogPaths):
      for (final path in changelogPaths) {
        stderr.writeln('$path has no "## $version" section.');
      }
      exitCode = 1;
  }
}
