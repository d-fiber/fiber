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

import 'package:caleb_ci/src/docs/docs_snippet.dart';
import 'package:caleb_ci/src/docs/snippet_package.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  const clock = DocsSnippet(page: 'docs/a.mdx', line: 10, path: 'lib/src/clock/clock_service.dart', code: 'a\n');

  group('SnippetPackage.byPage', () {
    test('makes one package for each page', () {
      // Arrange
      const other = DocsSnippet(page: 'docs/b.mdx', line: 3, path: 'lib/b.dart', code: '');

      // Act
      final packages = SnippetPackage.byPage(<DocsSnippet>[clock, other, clock]);

      // Assert
      expect(packages.map((package) => '${package.page} ${package.snippets.length}'), <String>[
        'docs/a.mdx 2',
        'docs/b.mdx 1',
      ]);
    });
  });

  group('SnippetPackage.problems', () {
    test('reports a file written twice and a path out of the package, at the line of the name', () {
      // Arrange
      const outside = DocsSnippet(page: 'docs/a.mdx', line: 20, path: 'bin/a.dart', code: '');
      const package = SnippetPackage(page: 'docs/a.mdx', snippets: <DocsSnippet>[clock, outside, clock]);

      // Act
      final problems = package.problems;

      // Assert
      expect(problems.map((problem) => problem.line), <int>[19, 9]);
      expect(problems.last.message, contains('written twice'));
    });
  });

  group('SnippetPackage.findingsOf', () {
    test('puts each diagnostic at its line of the page', () {
      // Arrange
      const package = SnippetPackage(page: 'docs/a.mdx', snippets: <DocsSnippet>[clock]);
      const report =
          'Analyzing a...\n'
          '  warning - lib/src/clock/clock_service.dart:4:3 - Do this. - service_overrides_call_extension\n'
          '     info - lib/gen/services.g.dart:2:1 - Do that. - unused_import\n';

      // Act
      final findings = package.findingsOf(report);

      // Assert
      expect(findings.map((finding) => finding.line), <int?>[13, null]);
      expect(findings.first.message, contains('warning: Do this. (service_overrides_call_extension)'));
      expect(findings.last.message, startsWith('lib/gen/services.g.dart:2: info'));
    });
  });

  group('SnippetPackage.writeTo', () {
    test('writes the files with the pubspec, the options and the overrides of the template', () {
      // Arrange
      final root = Directory.systemTemp.createTempSync('snippet_package_test_');
      addTearDown(() => root.deleteSync(recursive: true));
      final template = p.join(root.path, 'example', 'services');
      Directory(template).createSync(recursive: true);
      File(p.join(template, 'pubspec.yaml')).writeAsStringSync('name: services\n');
      File(p.join(template, 'analysis_options.yaml')).writeAsStringSync('include: a.yaml\n');
      File(p.join(template, 'pubspec_overrides.yaml'))
          .writeAsStringSync('dependency_overrides:\n  fiber_app_services:\n    path: ../../services\n');
      final directory = p.join(root.path, 'out');
      const package = SnippetPackage(page: 'docs/a.mdx', snippets: <DocsSnippet>[clock]);

      // Act
      package.writeTo(directory: directory, template: template);

      // Assert
      expect(File(p.join(directory, 'pubspec.yaml')).readAsStringSync(), 'name: services\n');
      expect(File(p.join(directory, 'analysis_options.yaml')).readAsStringSync(), 'include: a.yaml\n');
      expect(File(p.join(directory, 'lib', 'src', 'clock', 'clock_service.dart')).readAsStringSync(), 'a\n');
      expect(
        File(p.join(directory, 'pubspec_overrides.yaml')).readAsStringSync(),
        contains('"path": "${p.join(root.path, 'services')}"'),
      );
    });
  });
}
