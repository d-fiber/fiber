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
import 'package:caleb_ci/src/coverage/lcov.dart';
import 'package:caleb_ci/src/github.dart';

/// Prints the line coverage of a package from its `lcov.info`, and adds it to
/// the summary of the job in GitHub Actions.
///
/// A missing report is not an error: the package may have no test.
///
/// ```sh
/// dart run bin/coverage_summary.dart --package analytika_foundation \
///   --lcov ../../packages/shared/analytika/foundation/coverage/lcov.info
/// ```
void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('package', mandatory: true, help: 'The name of the package.')
    ..addOption('lcov', mandatory: true, help: 'The path of lcov.info.');
  final options = parser.parse(arguments);
  final name = options.option('package')!;
  final file = File(options.option('lcov')!);
  final github = GitHubActions();
  if (!file.existsSync()) {
    final message = 'No coverage report for `$name`.';
    stdout.writeln(message);
    github.appendSummary(message);
    return;
  }
  final markdown = LcovReport.parse(file.readAsStringSync()).markdown(packageName: name);
  stdout.writeln(markdown);
  github.appendSummary(markdown);
}
