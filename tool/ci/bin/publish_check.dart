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
import 'package:caleb_ci/src/github.dart';
import 'package:caleb_ci/src/release/publish_readiness.dart';
import 'package:caleb_ci/src/release/release_tag.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// Tells whether pub.dev can accept a package at a release tag.
///
/// The tag `v1.0.1` releases `fiber_app` and `fiber_services` at `1.0.1`;
/// the workflow runs this script once per package. In GitHub Actions, the
/// step gets the outputs `directory`, `version` and `ready`. Exits with 1,
/// after explaining why, when the package cannot be published:
/// `publish_to: none`, a path or git dependency, or a tag that does not match
/// the version of the pubspec.
///
/// ```sh
/// dart run bin/publish_check.dart --tag v1.0.0 --package fiber_app
/// ```
void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('tag', mandatory: true, help: 'The release tag.')
    ..addOption('package', mandatory: true, help: 'The package to publish.');
  final options = parser.parse(arguments);
  final github = GitHubActions();
  final tagName = options.option('tag')!;
  final tag = ReleaseTag.parse(tagName);
  if (tag == null) {
    stdout.writeln(
      github.errorLine(
        message:
            '$tagName is not a release tag: expected v<version>, such as v1.0.1.',
      ),
    );
    exitCode = 1;
    return;
  }
  final name = options.option('package')!;
  final repository = Repository.locate();
  final package = Workspace.load(repository: repository).named(name);
  if (package == null) {
    stdout.writeln(github.errorLine(message: 'No package named $name.'));
    exitCode = 1;
    return;
  }
  final version = tag.version;
  final readiness = PublishReadiness.of(
    pubspec: package.pubspec,
    tagVersion: version,
  );
  github
    ..setOutput(name: 'directory', value: package.path)
    ..setOutput(name: 'version', value: version)
    ..setOutput(name: 'ready', value: '${readiness.isReady}');
  if (readiness.isReady) {
    stdout.writeln('$name $version has nothing that pub.dev refuses.');
    return;
  }
  final explanation = readiness.explanation();
  stdout.writeln(explanation);
  if (github.isActive) {
    stdout.writeln(
      github.errorLine(
        message:
            '$name $version cannot be published on pub.dev yet: see the '
            'explanation in the log and in the summary.',
      ),
    );
  }
  github.appendSummary('## Publication of $name $version\n\n$explanation');
  exitCode = 1;
}
