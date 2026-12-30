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

import 'dart:convert';
import 'dart:io';

import 'package:caleb_ci/src/docs/docs_snippet.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// A problem found in the complete files of a page, at a line of the page.
final class SnippetFinding {
  /// The page, relative to the repository root.
  final String page;

  /// The line of [page], from 1, or null when the problem has no line there,
  /// such as a diagnostic in a generated file.
  final int? line;

  /// What is wrong.
  final String message;

  /// The problem [message] at [line] of [page].
  const SnippetFinding({required this.page, required this.message, this.line});
}

/// The complete files of one page of the docs, written as a services package
/// of their own, so that the analysis sees them as a project sees its files.
///
/// Every page is a package apart: two pages may write the same file, each its
/// own way. The package takes the pubspec and the analysis options of the
/// example services package of the repository, so a page is held to the
/// rules that the example follows.
///
/// ```dart
/// final package = SnippetPackage(page: 'docs/services/shape.mdx', snippets: snippets);
/// if (package.problems.isEmpty) package.writeTo(directory: directory, template: template);
/// final findings = package.findingsOf(report);
/// ```
final class SnippetPackage {
  /// The page the files are written in, relative to the repository root.
  final String page;

  /// The complete files of [page], in the order of the page.
  final List<DocsSnippet> snippets;

  /// The files of [snippets], written in [page].
  const SnippetPackage({required this.page, required this.snippets});

  /// The packages of [snippets], one for each page, in the order of the
  /// first file of each page.
  static List<SnippetPackage> byPage(List<DocsSnippet> snippets) {
    final pages = <String, List<DocsSnippet>>{};
    for (final snippet in snippets) {
      pages.putIfAbsent(snippet.page, () => <DocsSnippet>[]).add(snippet);
    }
    return <SnippetPackage>[
      for (final MapEntry(key: page, value: files) in pages.entries) SnippetPackage(page: page, snippets: files),
    ];
  }

  /// What keeps the files from being written: a path outside `lib/` and
  /// `test/`, or a path written twice in the page.
  List<SnippetFinding> get problems {
    final seen = <String>{};
    return <SnippetFinding>[
      for (final snippet in snippets)
        if (snippet.pathProblem case final problem?)
          SnippetFinding(page: page, line: snippet.line - 1, message: problem)
        else if (!seen.add(snippet.path))
          SnippetFinding(page: page, line: snippet.line - 1, message: 'The file ${snippet.path} is written twice.'),
    ];
  }

  /// Writes the package into [directory]: the files of [snippets], with the
  /// pubspec and the analysis options of [template], the example services
  /// package.
  ///
  /// The `pubspec_overrides.yaml` of [template], written by
  /// `tool/dev/clone.sh` to read `fiber_app_services` from `services/app`, is written
  /// too, its paths made absolute, so the page is checked against the same
  /// `fiber_app_services` as the example.
  void writeTo({required String directory, required String template}) {
    _copy(from: p.join(template, 'pubspec.yaml'), to: p.join(directory, 'pubspec.yaml'));
    _copy(from: p.join(template, 'analysis_options.yaml'), to: p.join(directory, 'analysis_options.yaml'));
    final overrides = File(p.join(template, 'pubspec_overrides.yaml'));
    if (overrides.existsSync()) {
      File(p.join(directory, 'pubspec_overrides.yaml'))
          .writeAsStringSync(absoluteOverrides(text: overrides.readAsStringSync(), from: template));
    }
    for (final snippet in snippets) {
      File(p.joinAll(<String>[directory, ...snippet.path.split('/')]))
        ..createSync(recursive: true)
        ..writeAsStringSync(snippet.code);
    }
  }

  /// The diagnostics of [report], the output of `dart analyze` in the
  /// package, each at its line of [page].
  ///
  /// A diagnostic in a file the page does not write, such as a generated
  /// one, is kept, without a line, under the path of that file.
  List<SnippetFinding> findingsOf(String report) {
    final findings = <SnippetFinding>[];
    for (final match in _diagnostic.allMatches(report)) {
      final severity = match.group(1)!;
      final path = p.posix.normalize(match.group(2)!.replaceAll(r'\', '/'));
      final line = int.parse(match.group(3)!);
      final message = '$severity: ${match.group(5)!} (${match.group(6)!})';
      final snippet = snippets.where((snippet) => snippet.path == path).firstOrNull;
      findings.add(
        snippet == null
            ? SnippetFinding(page: page, message: '$path:$line: $message')
            : SnippetFinding(page: page, line: snippet.line + line - 1, message: '${snippet.path}: $message'),
      );
    }
    return findings;
  }

  /// [text], a `pubspec_overrides.yaml` of the folder [from], with each
  /// `path:` made absolute, as JSON, which YAML reads too.
  static String absoluteOverrides({required String text, required String from}) {
    final yaml = loadYaml(text);
    final overrides = yaml is YamlMap ? yaml['dependency_overrides'] : null;
    final absolute = <String, Object?>{};
    if (overrides is YamlMap) {
      for (final MapEntry(:key, :value) in overrides.entries) {
        final path = value is YamlMap ? value['path'] : null;
        absolute['$key'] = path is String
            ? <String, String>{'path': p.normalize(p.join(from, path))}
            : jsonDecode(jsonEncode(value));
      }
    }
    return '${const JsonEncoder.withIndent('  ').convert(<String, Object?>{'dependency_overrides': absolute})}\n';
  }

  static void _copy({required String from, required String to}) {
    File(to)
      ..createSync(recursive: true)
      ..writeAsStringSync(File(from).readAsStringSync());
  }

  static final RegExp _diagnostic = RegExp(
    r'^\s*(error|warning|info) - (.+?):(\d+):(\d+) - (.*) - ([a-z0-9_]+)\s*$',
    multiLine: true,
  );
}
