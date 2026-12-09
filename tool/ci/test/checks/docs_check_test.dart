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

import 'package:caleb_ci/src/checks/docs_check.dart';
import 'package:caleb_ci/src/docs/docs_site.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  const check = DocsCheck();

  const config = '''
{
  "name": "Sample",
  "tabs": [{"id": "home", "title": "Home", "href": "/"}, {"id": "tools", "title": "Tools", "href": "/tools"}],
  "sidebar": [
    {"group": "Sample", "tab": "home", "pages": [{"title": "Introduction", "href": "/"}]},
    {"group": "Tools", "tab": "tools", "pages": [{"title": "cli", "href": "/tools/cli"}]}
  ],
  "redirects": {"/tools": "/tools/cli"}
}
''';

  String page({required String title, String body = ''}) =>
      '---\ntitle: "$title"\ndescription: "The $title page."\n---\n\n$body';

  /// A repository holding a valid site of two pages that link to each other,
  /// to a file of the repository and to a folder.
  Map<String, String> site() => <String, String>{
    'docs.json': config,
    'docs/index.mdx': page(
      title: 'Introduction',
      body:
          '## Packages\n\n'
          'Read [cli](/tools/cli#usage), the [tools](/tools), [the packages](#packages), '
          'the [README](https://github.com/d-fiber/fiber_flutter/blob/main/cli/README.md), '
          'the [example](https://github.com/d-fiber/fiber_flutter/tree/main/cli/example) and [Dart](https://dart.dev).\n',
    ),
    'docs/tools/cli.mdx': page(title: 'cli', body: '## Usage\n\nBack to [the introduction](/).\n'),
    'cli/README.md': '# cli\n\nSee ${DocsSite.url}/tools/cli#usage.\n',
    'cli/example/main.dart': 'void main() {}\n',
  };

  List<String> messages(Map<String, String> files) =>
      check.run(FixtureRepository.create(files).repository).map((finding) => finding.toString()).toList();

  test('a site whose pages are listed and whose links open something passes', () {
    // Arrange
    final files = site();

    // Act
    final found = messages(files);

    // Assert
    expect(found, isEmpty);
  });

  test('a missing docs.json is found', () {
    // Arrange
    final files = site()..remove('docs.json');

    // Act
    final found = messages(files);

    // Assert
    expect(found, <String>['docs.json: is missing.']);
  });

  test('a docs.json that is not JSON is found', () {
    // Arrange
    final files = site()..['docs.json'] = '{';

    // Act
    final found = messages(files);

    // Assert
    expect(found, hasLength(1));
    expect(found.single, startsWith('docs.json: cannot be read:'));
  });

  test('a page of the sidebar without its file is found', () {
    // Arrange
    final files = site()..remove('docs/tools/cli.mdx');

    // Act
    final found = messages(files);

    // Assert
    expect(found, <String>[
      'docs.json: lists the page /tools/cli, but docs/tools/cli.mdx and docs/tools/cli/index.mdx do not exist.',
    ]);
  });

  test('a page missing from the sidebar is found', () {
    // Arrange
    final files = site()..['docs/tools/old.mdx'] = page(title: 'old');

    // Act
    final found = messages(files);

    // Assert
    expect(found, <String>['docs/tools/old.mdx: is not listed in the sidebar of docs.json.']);
  });

  test('a page without title or description is found', () {
    // Arrange
    final files = site()..['docs/tools/cli.mdx'] = '---\ntitle: "cli"\n---\n\n## Usage\n';

    // Act
    final found = messages(files);

    // Assert
    expect(found, <String>['docs/tools/cli.mdx:1: has no description in its frontmatter.']);
  });

  test('a link to a page, a heading or a file that does not exist is found', () {
    // Arrange
    final files = site()
      ..['docs/tools/cli.mdx'] = page(
        title: 'cli',
        body:
            '## Usage\n\n'
            '[a](/tools/old) [b](/#nothing) [c](#nothing)\n'
            '[d](https://github.com/d-fiber/fiber_flutter/blob/main/cli/missing.md) [e](../README.md)\n',
      );

    // Act
    final found = messages(files);

    // Assert
    expect(found, <String>[
      'docs/tools/cli.mdx:8: links to /tools/old, which is no page of the site.',
      'docs/tools/cli.mdx:8: links to /#nothing, which is no heading of /.',
      'docs/tools/cli.mdx:8: links to #nothing, which is no heading of the page.',
      'docs/tools/cli.mdx:9: links to https://github.com/d-fiber/fiber_flutter/blob/main/cli/missing.md, but cli/missing.md does not exist.',
      'docs/tools/cli.mdx:9: links to ../README.md: use the route of a page, or the GitHub URL of a file.',
    ]);
  });

  test('a link to the site from a file of the repository that opens no page is found', () {
    // Arrange
    final files = site()
      ..['cli/lib/cli.dart'] = '/// See ${DocsSite.url}/tools/cli#options.\nvoid run() {}\n';

    // Act
    final found = messages(files);

    // Assert
    expect(found, <String>['cli/lib/cli.dart:1: links to /tools/cli#options, which is no heading of /tools/cli.']);
  });

  test('a tab or a redirect that opens no page is found', () {
    // Arrange
    final files = site()..['docs.json'] = config.replaceFirst('"/tools": "/tools/cli"', '"/tools": "/tools/gone"');

    // Act
    final found = messages(files);

    // Assert
    expect(found, <String>['docs.json: redirects /tools to /tools/gone, which is not a page.']);
  });
}
