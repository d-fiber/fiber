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

import 'package:caleb_ci/src/docs/markdown_file.dart';
import 'package:test/test.dart';

void main() {
  const readme =
      '# Fiber\n'
      '\n'
      'A framework.\n'
      '\n'
      '## Getting started\n'
      '\n'
      'Install it.\n'
      '\n'
      '### Start the app\n'
      '\n'
      '```markdown\n'
      '## Not a section\n'
      '```\n'
      '\n'
      '## Working on the repository\n'
      '\n'
      'Run the checks.\n';

  List<String> texts(List<SourceLine> lines) => <String>[for (final line in lines) line.text];

  String mdx(String markdown) => toMdx(lines: MarkdownFile(markdown).lines(), link: (target, line) => target);

  group('MarkdownFile', () {
    test('the sections are the ## headings outside code', () {
      // Arrange
      final file = MarkdownFile(readme);

      // Act
      final titles = file.titles;

      // Assert
      expect(titles, <String>['Getting started', 'Working on the repository']);
    });

    test('the lines leave out the # title and the omitted sections', () {
      // Arrange
      final file = MarkdownFile(readme);

      // Act
      final lines = file.lines(omitted: <String>['Getting started', 'Working on the repository']);

      // Assert
      expect(texts(lines), <String>['A framework.']);
    });

    test('a section is kept alone, its headings one level up', () {
      // Arrange
      final file = MarkdownFile(readme);

      // Act
      final lines = file.lines(section: 'Getting started');

      // Assert
      expect(texts(lines), <String>[
        'Install it.',
        '',
        '## Start the app',
        '',
        '```markdown',
        '## Not a section',
        '```',
      ]);
    });

    test('the lines keep their number in the source', () {
      // Arrange
      final file = MarkdownFile(readme);

      // Act
      final lines = file.lines(section: 'Getting started');

      // Assert
      expect(lines.first.number, 7);
    });
  });

  group('describe', () {
    test('is the first sentence of the first paragraph, as plain text', () {
      // Arrange
      final lines = MarkdownFile(
        '# a\n\n| x |\n\n> [!NOTE]\n\nUse [`Money`](money.md) for **prices**. It rounds.\nNext line.\n',
      ).lines();

      // Act
      final description = describe(lines);

      // Assert
      expect(description, 'Use Money for prices.');
    });

    test('is empty without prose', () {
      // Arrange
      final lines = MarkdownFile('# a\n\n```dart\nvoid main() {}\n```\n').lines();

      // Act
      final description = describe(lines);

      // Assert
      expect(description, isEmpty);
    });
  });

  group('toMdx', () {
    test('escapes <, { and } outside code', () {
      // Arrange
      const markdown = 'A Provider<T> holds {state}.\n';

      // Act
      final text = mdx(markdown);

      // Assert
      expect(text, 'A Provider\\<T> holds \\{state\\}.\n');
    });

    test('leaves code spans and code blocks as they are', () {
      // Arrange
      const markdown = 'Use `List<int>` and ``a ` {b}``.\n\n```dart\nfinal m = <String, int>{};\n```\n';

      // Act
      final text = mdx(markdown);

      // Assert
      expect(text, markdown);
    });

    test('a code span that goes on to the next line stays code', () {
      // Arrange
      const markdown = 'Call `Provider<A>(\ncreate: {})` then <b>.\n';

      // Act
      final text = mdx(markdown);

      // Assert
      expect(text, 'Call `Provider<A>(\ncreate: {})` then \\<b>.\n');
    });

    test('an autolink becomes a Markdown link', () {
      // Arrange
      const markdown = 'See <https://example.com/a>.\n';

      // Act
      final text = mdx(markdown);

      // Assert
      expect(text, 'See [https://example.com/a](https://example.com/a).\n');
    });

    test('each link target goes through link with its line', () {
      // Arrange
      final lines = MarkdownFile('# a\n\nSee [`x`](x.md#y).\n\nAnd [z](../z.md).\n').lines();
      final seen = <String>[];

      // Act
      final text = toMdx(
        lines: lines,
        link: (target, line) {
          seen.add('$line $target');
          return '/page';
        },
      );

      // Assert
      expect(seen, <String>['3 x.md#y', '5 ../z.md']);
      expect(text, 'See [`x`](/page).\n\nAnd [z](/page).\n');
    });
  });
}
