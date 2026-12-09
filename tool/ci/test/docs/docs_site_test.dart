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

import 'package:caleb_ci/src/docs/docs_site.dart';
import 'package:test/test.dart';

import '../support/sample_site.dart';

void main() {
  test('the home page and the routes that others continue are index files', () {
    // Arrange
    final files = <String>[for (final page in sampleSite.pages) sampleSite.fileOf(page)];

    // Act
    final routes = <String>[for (final page in sampleSite.pages) page.route];

    // Assert
    expect(routes, <String>['/', '/getting-started', '/app', '/app/provider', '/tools/cli']);
    expect(files, <String>[
      'docs/index.mdx',
      'docs/getting-started.mdx',
      'docs/app/index.mdx',
      'docs/app/provider.mdx',
      'docs/tools/cli.mdx',
    ]);
  });

  test('a source is linked to the page that holds all of it', () {
    // Arrange
    const source = 'README.md';

    // Act
    final page = sampleSite.pageOf(source);

    // Assert
    expect(page?.route, '/');
    expect(sampleSite.pageOf('missing.md'), isNull);
  });

  test('the sidebar lists the groups and the pages in order, each group in its tab', () {
    // Arrange
    final config = jsonDecode(sampleSite.config) as Map<String, Object?>;

    // Act
    final sidebar = config['sidebar']! as List<Object?>;

    // Assert
    expect(
      jsonEncode(sidebar),
      jsonEncode(<Object>[
        <String, Object>{
          'group': 'Start',
          'tab': 'home',
          'pages': <Object>[
            <String, String>{'title': 'Introduction', 'href': '/'},
            <String, String>{'title': 'Getting started', 'href': '/getting-started'},
          ],
        },
        <String, Object>{
          'group': 'Guides',
          'tab': 'app',
          'pages': <Object>[
            <String, String>{'title': 'Overview', 'href': '/app'},
            <String, String>{'title': 'provider', 'href': '/app/provider'},
          ],
        },
        <String, Object>{
          'group': 'Command line',
          'tab': 'tools',
          'pages': <Object>[
            <String, String>{'title': 'fiber', 'href': '/tools/cli'},
          ],
        },
      ]),
    );
  });

  test('the tabs keep their order, and a tab without its own page redirects to its first page', () {
    // Arrange
    final config = jsonDecode(sampleSite.config) as Map<String, Object?>;

    // Act
    final tabs = <Object?>[for (final tab in config['tabs']! as List<Object?>) (tab! as Map<String, Object?>)['href']];

    // Assert
    expect(tabs, <String>['/', '/app', '/tools']);
    expect(config['redirects'], <String, String>{'/tools': '/tools/cli'});
    expect(config['name'], 'Sample');
  });

  test('a link to the repository points at the branch on GitHub', () {
    // Arrange
    const path = 'example/lib';

    // Act
    final folder = sampleSite.githubUrl(path, folder: true);
    final file = sampleSite.githubUrl('$path/main.dart', folder: false);

    // Assert
    expect(folder, 'https://github.com/acme/sample/tree/main/example/lib');
    expect(file, 'https://github.com/acme/sample/blob/main/example/lib/main.dart');
  });

  test('the config is JSON that ends with a line break', () {
    // Arrange
    final config = sampleSite.config;

    // Act
    final lastCharacter = config.substring(config.length - 1);

    // Assert
    expect(lastCharacter, '\n');
    expect(() => jsonDecode(config), returnsNormally);
    expect(DocsSite.configPath, 'docs.json');
  });
}
