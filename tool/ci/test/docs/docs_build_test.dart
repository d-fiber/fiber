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

import 'package:caleb_ci/src/docs/docs_build.dart';
import 'package:caleb_ci/src/docs/docs_site.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';
import '../support/sample_site.dart';

void main() {
  DocsBuild build({Map<String, String> files = sampleSiteFiles, DocsSite site = sampleSite}) =>
      DocsBuild.of(site: site, repository: FixtureRepository.create(files).repository);

  test('the build writes docs.json and one page per entry of the sidebar', () {
    // Arrange
    final docs = build();

    // Act
    final paths = docs.files.keys.toList();

    // Assert
    expect(docs.problems, isEmpty);
    expect(paths, <String>[
      'docs.json',
      'docs/index.mdx',
      'docs/getting-started.mdx',
      'docs/app/index.mdx',
      'docs/app/provider.mdx',
      'docs/tools/cli.mdx',
    ]);
  });

  test('a page starts with its title, its description and where it comes from', () {
    // Arrange
    final docs = build();

    // Act
    final page = docs.files['docs/app/provider.mdx']!;

    // Assert
    expect(
      page,
      '---\n'
      'title: "provider"\n'
      'description: "State for screens, in a Provider<T>."\n'
      '---\n'
      '\n'
      '{/* Generated from app/doc/provider.md by tool/ci/bin/generate_docs.dart: edit the source, not this file. */}\n'
      '\n'
      'State for screens, in a `Provider<T>`. Back to [the app](/app).\n',
    );
  });

  test('a link to a source becomes the route of its page, with its anchor', () {
    // Arrange
    final docs = build();

    // Act
    final app = docs.files['docs/app/index.mdx']!;
    final start = docs.files['docs/getting-started.mdx']!;

    // Assert
    expect(app, contains('[provider guide](/app/provider#testing)'));
    expect(start, contains('[the command](/tools/cli#install)'));
  });

  test('a link to a file or a folder that is not a page points at GitHub', () {
    // Arrange
    final docs = build();

    // Act
    final app = docs.files['docs/app/index.mdx']!;
    final cli = docs.files['docs/tools/cli.mdx']!;
    final start = docs.files['docs/getting-started.mdx']!;

    // Assert
    expect(app, contains('[internals](https://github.com/acme/sample/blob/main/app/doc/internals.md)'));
    expect(cli, contains('[main](https://github.com/acme/sample/blob/main/example/lib/main.dart)'));
    expect(cli, contains('[https://example.com](https://example.com)'));
    expect(start, contains('[the example](https://github.com/acme/sample/tree/main/example/lib)'));
  });

  test('the README is split between the introduction and getting started', () {
    // Arrange
    final docs = build();

    // Act
    final home = docs.files['docs/index.mdx']!;
    final start = docs.files['docs/getting-started.mdx']!;

    // Assert
    expect(home, contains('A sample framework, see [the app](/app).'));
    expect(home, isNot(contains('Install')));
    expect(start, contains('Install [the command]'));
    expect(start, isNot(contains('A sample framework')));
  });

  test('a link that leads nowhere is a problem at its line', () {
    // Arrange
    final files = <String, String>{...sampleSiteFiles, 'app/doc/provider.md': '# provider\n\nSee [gone](gone.md).\n'};

    // Act
    final docs = build(files: files);

    // Assert
    expect(docs.problems.map((problem) => problem.toString()), <String>[
      'app/doc/provider.md:3: links to gone.md, which is neither a page nor a repository file.',
    ]);
  });

  test('a missing source and a missing section are problems', () {
    // Arrange
    final files = <String, String>{...sampleSiteFiles, 'README.md': '# Sample\n\nNo sections.\n'}
      ..remove('cli/README.md');

    // Act
    final docs = build(files: files);

    // Assert
    expect(docs.problems.map((problem) => problem.toString()), <String>[
      'README.md: has no section "## Getting started".',
      'README.md: has no section "## Getting started".',
      'cli/README.md: is the source of /tools/cli, but does not exist.',
    ]);
  });

  test('a page outside the route of its tab is a problem', () {
    // Arrange
    const site = DocsSite(
      name: 'Sample',
      description: 'A sample site.',
      repository: 'acme/sample',
      tabs: <DocsTab>[
        DocsTab(
          id: 'tools',
          title: 'Tools',
          href: '/tools',
          groups: <DocsGroup>[
            DocsGroup(
              title: 'Command line',
              pages: <DocsPage>[DocsPage(title: 'fiber', route: '/cli', source: 'cli/README.md')],
            ),
          ],
        ),
      ],
    );

    // Act
    final docs = build(site: site);

    // Assert
    expect(docs.problems.map((problem) => problem.toString()), <String>[
      'cli/README.md: the route /cli is not under /tools, its tab.',
    ]);
  });
}
