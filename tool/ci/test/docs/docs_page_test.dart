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

import 'package:caleb_ci/src/docs/docs_page.dart';
import 'package:test/test.dart';

void main() {
  group('DocsPage.parse', () {
    test('reads the frontmatter without its quotes', () {
      // Arrange
      const text = '---\ntitle: "log"\ndescription: "Logs, \\"encrypted\\"."\n---\n\nText.\n';

      // Act
      final page = DocsPage.parse(text);

      // Assert
      expect(page.frontmatter, <String, String>{'title': 'log', 'description': 'Logs, "encrypted".'});
    });

    test('has no frontmatter when the page does not start with one', () {
      // Arrange
      const text = '# log\n\nText.\n';

      // Act
      final page = DocsPage.parse(text);

      // Assert
      expect(page.frontmatter, isEmpty);
    });

    test('reads the links with their line, outside code', () {
      // Arrange
      const text =
          '---\ntitle: "a"\ndescription: "b"\n---\n\n'
          'See [env](/data/env) and [usage](#usage).\n'
          '`[not](a-link)`\n'
          '```dart\n[not](a-link)\n```\n'
          '[file](https://github.com/d-fiber/fiber_flutter/blob/main/README.md "title")\n';

      // Act
      final page = DocsPage.parse(text);

      // Assert
      expect(page.links.map((link) => '${link.line} ${link.target}'), <String>[
        '6 /data/env',
        '6 #usage',
        '11 https://github.com/d-fiber/fiber_flutter/blob/main/README.md',
      ]);
    });

    test('gives each heading a unique anchor, outside code', () {
      // Arrange
      const text = '## Usage\n\n### Edge cases\n\n```sh\n# not a heading\n```\n\n## Edge cases\n';

      // Act
      final page = DocsPage.parse(text);

      // Assert
      expect(page.anchors, <String>['usage', 'edge-cases', 'edge-cases-1']);
    });
  });

  group('slug', () {
    test('drops the punctuation and the code marks, and joins the words with hyphens', () {
      // Arrange
      const headings = <String>["Another language than the app's", 'Builders & notifiers', 'The `hooks` block'];

      // Act
      final anchors = headings.map(slug).toList();

      // Assert
      expect(anchors, <String>['another-language-than-the-apps', 'builders--notifiers', 'the-hooks-block']);
    });

    test('keeps the text of a link and the underscores', () {
      // Arrange
      const heading = 'The [fiber_app](/app) rules';

      // Act
      final anchor = slug(heading);

      // Assert
      expect(anchor, 'the-fiber_app-rules');
    });
  });
}
