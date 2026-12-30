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
import 'package:caleb_ci/src/docs/docs_snippet.dart';
import 'package:caleb_ci/src/docs/snippet_package.dart';
import 'package:caleb_ci/src/github.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:path/path.dart' as p;

/// Analyzes the complete files that the pages of the docs site write, with
/// the rules of `fiber_app_services`, so that a page never shows a form the
/// rules refuse.
///
/// A `dart` block of a page is a complete file when its first line is
/// `// file: <path>`, such as `// file: lib/src/tasks/task_service.dart`.
/// The complete files of a page become a services package of their own, in
/// a temporary folder, with the pubspec and the analysis options of
/// `example/services`. The script fetches its dependencies, runs
/// `dart run fiber_app_services:build`, then `dart analyze --fatal-infos`, and
/// prints each diagnostic at its line of the page. The other blocks are
/// fragments and are left alone. `--page` keeps only the pages named;
/// `--keep` leaves the temporary packages on the disk to look into them.
///
/// Exits with 1 when one page has a diagnostic, after checking every page.
///
/// ```sh
/// dart run bin/analyze_docs.dart
/// dart run bin/analyze_docs.dart --page docs/services/shape.mdx --keep
/// ```
void main(List<String> arguments) {
  final parser = ArgParser()
    ..addMultiOption('page', help: 'Analyze only the page at this path, relative to the repository root.')
    ..addFlag('keep', negatable: false, help: 'Keep the temporary packages and print where they are.')
    ..addFlag('help', abbr: 'h', negatable: false);
  final options = parser.parse(arguments);
  if (options.flag('help')) {
    stdout.writeln(parser.usage);
    return;
  }
  final repository = Repository.locate();
  final names = options.multiOption('page');
  final pages = repository
      .files()
      .where((path) => path.startsWith('docs/') && path.endsWith('.mdx'))
      .where((path) => names.isEmpty || names.contains(path))
      .toList();
  final packages = SnippetPackage.byPage(<DocsSnippet>[
    for (final page in pages) ...DocsSnippet.parse(page: page, text: repository.read(page)),
  ]);
  if (packages.isEmpty) {
    stdout.writeln('No page writes a complete file.');
    return;
  }
  final template = repository.absolute('example/services');
  final temporary = Directory.systemTemp.createTempSync('fiber_docs_');
  final github = GitHubActions();
  var isFailed = false;
  for (final package in packages) {
    final directory = p.join(temporary.path, p.withoutExtension(package.page).replaceAll('/', '_'));
    stdout.writeln('${package.page}: ${package.snippets.length} files in $directory');
    final findings = _check(package: package, directory: directory, template: template);
    for (final finding in findings) {
      stdout.writeln(github.errorLine(message: finding.message, file: finding.page, line: finding.line));
    }
    isFailed = isFailed || findings.isNotEmpty;
  }
  if (options.flag('keep')) {
    stdout.writeln('The packages are kept in ${temporary.path}.');
  } else {
    temporary.deleteSync(recursive: true);
  }
  stdout.writeln(isFailed ? 'Some pages show code the rules refuse.' : 'Every complete file of the docs passes.');
  exitCode = isFailed ? 1 : 0;
}

List<SnippetFinding> _check({required SnippetPackage package, required String directory, required String template}) {
  final problems = package.problems;
  if (problems.isNotEmpty) return problems;
  package.writeTo(directory: directory, template: template);
  final steps = <List<String>>[
    <String>['flutter', 'pub', 'get'],
    <String>['dart', 'run', 'fiber_app_services:build'],
  ];
  for (final step in steps) {
    final result = _run(step, directory: directory);
    if (result.exitCode != 0) {
      return <SnippetFinding>[
        SnippetFinding(page: package.page, message: '${step.join(' ')} failed:\n${_output(result)}'),
      ];
    }
  }
  final analysis = _run(<String>['dart', 'analyze', '--fatal-infos'], directory: directory);
  final findings = package.findingsOf(_output(analysis));
  if (analysis.exitCode != 0 && findings.isEmpty) {
    return <SnippetFinding>[SnippetFinding(page: package.page, message: 'dart analyze failed:\n${_output(analysis)}')];
  }
  return findings;
}

ProcessResult _run(List<String> command, {required String directory}) => Process.runSync(
  command.first,
  command.skip(1).toList(),
  workingDirectory: directory,
  runInShell: Platform.isWindows,
);

String _output(ProcessResult result) => '${result.stdout}${result.stderr}'.trimRight();
