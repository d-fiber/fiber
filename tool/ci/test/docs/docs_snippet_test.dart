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

import 'package:caleb_ci/src/docs/docs_snippet.dart';
import 'package:test/test.dart';

void main() {
  group('DocsSnippet.parse', () {
    test('reads a dart block that names its file, from the line after the name', () {
      // Arrange
      const text =
          '---\ntitle: "a"\ndescription: "b"\n---\n\n'
          "```dart\n// file: lib/src/clock/clock_service.dart\nimport 'a.dart';\n\nvoid main() {}\n```\n";

      // Act
      final snippets = DocsSnippet.parse(page: 'docs/a.mdx', text: text);

      // Assert
      expect(snippets.single.page, 'docs/a.mdx');
      expect(snippets.single.path, 'lib/src/clock/clock_service.dart');
      expect(snippets.single.line, 8);
      expect(snippets.single.code, "import 'a.dart';\n\nvoid main() {}\n");
    });

    test('leaves out the fragments and the blocks of other languages', () {
      // Arrange
      const text =
          '```dart\nfinal a = 1;\n```\n'
          '```yaml\n// file: lib/a.dart\n```\n'
          '````md\n```dart\n// file: lib/b.dart\n```\n````\n';

      // Act
      final snippets = DocsSnippet.parse(page: 'docs/a.mdx', text: text);

      // Assert
      expect(snippets, isEmpty);
    });

    test('reads every complete file of the page in its order', () {
      // Arrange
      const text =
          '```dart\n// file: lib/a.dart\n```\n\n~~~dart title="b"\n//file:test/b_test.dart\nvoid main() {}\n~~~\n';

      // Act
      final snippets = DocsSnippet.parse(page: 'docs/a.mdx', text: text);

      // Assert
      expect(snippets.map((snippet) => '${snippet.line} ${snippet.path}'), <String>[
        '3 lib/a.dart',
        '7 test/b_test.dart',
      ]);
    });
  });

  group('DocsSnippet.pathProblem', () {
    test('accepts a Dart file of lib and of test', () {
      // Arrange
      const paths = <String>['lib/src/a/a_service.dart', 'test/a/a_service_test.dart'];

      // Act
      final problems = paths.map((path) => DocsSnippet(page: 'p', line: 1, path: path, code: '').pathProblem);

      // Assert
      expect(problems, everyElement(isNull));
    });

    test('refuses a file that is not Dart, outside lib and test, or out of the package', () {
      // Arrange
      const paths = <String>['lib/a.yaml', 'bin/a.dart', 'lib/../../a.dart', '/lib/a.dart'];

      // Act
      final problems = paths.map((path) => DocsSnippet(page: 'p', line: 1, path: path, code: '').pathProblem);

      // Assert
      expect(problems, everyElement(isNotNull));
    });
  });
}
