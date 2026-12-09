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

import 'package:caleb_ci/src/checks/analyzer_plugins_check.dart';
import 'package:caleb_ci/src/checks/app_sources_check.dart';
import 'package:caleb_ci/src/checks/comments/comment_check.dart';
import 'package:caleb_ci/src/checks/docs_check.dart';
import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/checks/header_check.dart';
import 'package:caleb_ci/src/checks/inner_packages_check.dart';
import 'package:caleb_ci/src/checks/layers_check.dart';
import 'package:caleb_ci/src/checks/native_plugins_check.dart';
import 'package:caleb_ci/src/checks/record_check.dart';
import 'package:caleb_ci/src/checks/services_app_check.dart';
import 'package:caleb_ci/src/checks/services_sources_check.dart';
import 'package:caleb_ci/src/checks/shared_packages_check.dart';
import 'package:caleb_ci/src/checks/shared_version_check.dart';
import 'package:caleb_ci/src/checks/version_check.dart';
import 'package:caleb_ci/src/docs/fiber_docs.dart';
import 'package:caleb_ci/src/github.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// A rule of the repository that a script of `bin/` checks.
enum RepositoryRule {
  /// The Fiber header on every hand-written Dart file.
  header,

  /// No comment in the native code of the plugins, nor in YAML and JSON.
  comments,

  /// No record and no `.indexed` in hand-written Dart.
  records,

  /// The version of each package matches its changelog.
  versions,

  /// `fiber_app`, `fiber_services` and `fiber_cli` have the same version.
  sharedVersion,

  /// Only `fiber_app`, `fiber_services` and `packages/` declare the packages
  /// of `packages/`.
  innerPackages,

  /// Only `fiber_services` is a Flutter plugin with native code.
  nativePlugins,

  /// No package of the services side declares `fiber_app`.
  servicesApp,

  /// No package of `packages/core`, `packages/database` or `packages/shared`
  /// declares a package of the services, and the app declares no
  /// `fiber_json`.
  layers,

  /// The app side and the services side of `packages/shared` never declare
  /// each other, a foundation declares neither, and the app imports a
  /// foundation only through the libraries it opens to the app.
  sharedPackages,

  /// No analyzer plugin depends on Flutter or on a package with build hooks.
  analyzerPlugins,

  /// `fiber/app/lib/src` holds only its family folders, at most three levels
  /// deep, and no runtime family imports `tooling`.
  appSources,

  /// `fiber/services/lib/src` holds only its family folders, at most three
  /// levels deep, and no runtime family imports `tooling`.
  servicesSources,

  /// `docs.json` and `docs/` are what `generate_docs.dart` writes from the
  /// READMEs and the guides.
  docs;

  /// The check of this rule on [repository].
  RepositoryCheck checkFor(Repository repository) => switch (this) {
    RepositoryRule.header => HeaderCheck(repository.read(HeaderCheck.referencePath)),
    RepositoryRule.comments => CommentCheck(Workspace.load(repository: repository)),
    RepositoryRule.records => const RecordCheck(),
    RepositoryRule.versions => VersionCheck(Workspace.load(repository: repository)),
    RepositoryRule.sharedVersion => SharedVersionCheck(workspace: Workspace.load(repository: repository)),
    RepositoryRule.innerPackages => InnerPackagesCheck(workspace: Workspace.load(repository: repository)),
    RepositoryRule.nativePlugins => NativePluginsCheck(Workspace.load(repository: repository)),
    RepositoryRule.servicesApp => ServicesAppCheck(Workspace.load(repository: repository)),
    RepositoryRule.layers => LayersCheck(Workspace.load(repository: repository)),
    RepositoryRule.sharedPackages => SharedPackagesCheck(Workspace.load(repository: repository)),
    RepositoryRule.analyzerPlugins => AnalyzerPluginsCheck(Workspace.load(repository: repository)),
    RepositoryRule.appSources => const AppSourcesCheck(),
    RepositoryRule.servicesSources => const ServicesSourcesCheck(),
    RepositoryRule.docs => const DocsCheck(fiberDocs),
  };
}

/// Runs the checks of [rules] on the repository of the current directory,
/// prints every finding and returns the exit code: 0 when every check passed,
/// 1 otherwise.
///
/// In GitHub Actions, each finding is an error annotation and a table of the
/// checks goes to the summary of the job.
int runRules(List<RepositoryRule> rules) {
  final repository = Repository.locate();
  final github = GitHubActions();
  final outcomes = <CheckOutcome>[
    for (final rule in rules) CheckOutcome.run(check: rule.checkFor(repository), repository: repository),
  ];
  for (final outcome in outcomes) {
    outcome.lines(github).forEach(stdout.writeln);
  }
  github.appendSummary(
    <String>[
      '## Repository rules',
      '',
      '| Check | Result | Findings |',
      '| --- | --- | --- |',
      for (final outcome in outcomes) outcome.summaryRow,
      '',
    ].join('\n'),
  );
  return outcomes.every((outcome) => outcome.passed) ? 0 : 1;
}
