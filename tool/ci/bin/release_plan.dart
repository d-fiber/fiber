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
import 'package:caleb_ci/src/affected/matrix.dart';
import 'package:caleb_ci/src/github.dart';
import 'package:caleb_ci/src/release/git_dependency.dart';
import 'package:caleb_ci/src/release/release_notes.dart';
import 'package:caleb_ci/src/release/release_plan.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// Decides whether a push to `main` releases `fiber_app`, `fiber_services`
/// and `fiber_cli`, by comparing their shared `version` with the commit
/// before the push.
///
/// The packages are released together under one tag `v<version>`. In GitHub
/// Actions, the step gets the outputs `has_release`, and when it is true
/// `version`, `tag`, `packages` and `dependencies` (the pubspec lines of an
/// app that depends on the umbrella packages, `fiber_cli` left out since an
/// app never depends on it). Exits with 1 when the packages have different
/// versions, or when the version changed without a CHANGELOG.md section in
/// each package.
///
/// ```sh
/// dart run bin/release_plan.dart --base HEAD^
/// ```
void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('base', defaultsTo: 'HEAD^', help: 'The commit before.')
    ..addMultiOption(
      'packages',
      defaultsTo: ReleasePlanner.releasedPackages,
      help: 'The packages released together.',
    );
  final options = parser.parse(arguments);
  final repository = Repository.locate();
  final github = GitHubActions();
  var base = options.option('base')!;
  if (base != 'HEAD^' && !repository.hasCommit(base)) {
    stdout.writeln('The commit $base is unknown: comparing with HEAD^.');
    base = 'HEAD^';
  }
  if (!repository.hasCommit(base)) {
    stdout.writeln('No previous commit: nothing to release.');
    github.setOutput(name: 'has_release', value: 'false');
    return;
  }
  final plan = ReleasePlanner(
    repository: repository,
    workspace: Workspace.load(repository: repository),
  ).plan(base: base, packageNames: options.multiOption('packages'));
  plan.descriptions.forEach(stdout.writeln);
  github
    ..setOutput(
      name: 'has_release',
      value: '${plan.action == ReleaseAction.release}',
    )
    ..appendSummary(
      <String>[
        '## Release plan',
        '',
        for (final line in plan.descriptions) '- $line',
        '',
      ].join('\n'),
    );
  switch (plan.action) {
    case ReleaseAction.release:
      _setReleaseOutputs(github: github, plan: plan);
    case ReleaseAction.missingNotes:
      _reportMissingNotes(github: github, plan: plan);
    case ReleaseAction.versionMismatch:
      _reportVersionMismatch(github: github, plan: plan);
    case ReleaseAction.unchanged || ReleaseAction.alreadyTagged:
      break;
  }
}

void _setReleaseOutputs({
  required GitHubActions github,
  required ReleasePlan plan,
}) {
  final tag = plan.tag!;
  final dependencies = <String>[
    for (final package in plan.packages)
      if (umbrellaPackages.contains(package.package.name))
        ...GitDependency(
          name: package.package.name,
          directory: package.package.path,
          tag: tag,
          url: github.repositoryUrl,
        ).lines(),
  ];
  github
    ..setOutput(name: 'version', value: tag.version)
    ..setOutput(name: 'tag', value: tag.name)
    ..setOutput(
      name: 'packages',
      value: plan.packages.map((package) => package.package.name).join(','),
    )
    ..setOutput(name: 'dependencies', value: dependencies.join('\n'));
}

void _reportMissingNotes({
  required GitHubActions github,
  required ReleasePlan plan,
}) {
  final notes = plan.notes;
  if (notes is! MissingReleaseNotes) return;
  for (final path in notes.changelogPaths) {
    stdout.writeln(
      github.errorLine(
        message:
            'Add a "## ${plan.version}" section to $path before releasing '
            '${plan.tag?.name}.',
        file: path,
      ),
    );
  }
  exitCode = 1;
}

void _reportVersionMismatch({
  required GitHubActions github,
  required ReleasePlan plan,
}) {
  final versions = plan.packages
      .map((package) => '${package.package.name} ${package.version ?? 'none'}')
      .join(', ');
  stdout.writeln(
    github.errorLine(
      message:
          'The released packages must have the same version, because they share '
          'one tag v<version>: $versions.',
    ),
  );
  exitCode = 1;
}
