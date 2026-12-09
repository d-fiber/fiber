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

/// A page of the docs.page site, made from one Markdown file of the
/// repository.
///
/// The file stays the only place the text is written: the page is generated
/// from it, so a README and its page never drift apart.
///
/// ```dart
/// const page = DocsPage(title: 'provider', route: '/app/provider', source: 'fiber/app/doc/provider.md');
/// ```
final class DocsPage {
  /// The title shown in the sidebar and at the top of the page.
  final String title;

  /// The path of the page on the site, such as `/app/provider`, or `/` for
  /// the home page.
  final String route;

  /// The Markdown file the page is made from, relative to the repository
  /// root.
  final String source;

  /// The title of the `##` section of [source] the page holds alone, or null
  /// when the page holds the whole file.
  ///
  /// It splits a long file into several pages, such as the getting started
  /// part of the root README.
  final String? section;

  /// The titles of the `##` sections of [source] the page leaves out, such as
  /// the part of a README written for the maintainers.
  final List<String> omittedSections;

  /// A page titled [title] at [route], made from [source].
  const DocsPage({
    required this.title,
    required this.route,
    required this.source,
    this.section,
    this.omittedSections = const <String>[],
  });
}

/// A titled group of pages in the sidebar.
final class DocsGroup {
  /// The label of the group.
  final String title;

  /// The pages, in the order of the sidebar.
  final List<DocsPage> pages;

  /// A group labelled [title] that lists [pages].
  const DocsGroup({required this.title, required this.pages});
}

/// A tab of the site header, with the groups its sidebar shows.
///
/// docs.page picks the tab whose [href] is the longest prefix of the current
/// page, so every page of a tab has a route under its [href].
final class DocsTab {
  /// The stable identifier the sidebar groups refer to.
  final String id;

  /// The label of the tab.
  final String title;

  /// The path the tab opens. When no page has this route, the site redirects
  /// it to the first page of the tab.
  final String href;

  /// The groups of the sidebar while the tab is open.
  final List<DocsGroup> groups;

  /// A tab labelled [title] that opens [href] and shows [groups].
  const DocsTab({required this.id, required this.title, required this.href, required this.groups});

  /// The pages of every group, in the order of the sidebar.
  List<DocsPage> get pages => <DocsPage>[for (final group in groups) ...group.pages];
}

/// The whole docs.page site: its name, its tabs and where its files come
/// from.
///
/// The order of [tabs], of their groups and of their pages is the order of
/// the site, and docs.page also uses it for the previous and next links.
final class DocsSite {
  /// The name shown in the header.
  final String name;

  /// The description used for the metadata of the pages.
  final String description;

  /// The GitHub repository, as `owner/name`.
  final String repository;

  /// The branch the site is published from, and the one the links to the
  /// files of the repository point at.
  final String branch;

  /// The tabs, in the order of the header.
  final List<DocsTab> tabs;

  /// A site named [name], published from [branch] of [repository].
  const DocsSite({
    required this.name,
    required this.description,
    required this.repository,
    required this.tabs,
    this.branch = 'main',
  });

  /// The folder docs.page reads the pages from.
  static const String folder = 'docs';

  /// The configuration file docs.page reads at the repository root.
  static const String configPath = 'docs.json';

  /// Every page, in the order of the site.
  List<DocsPage> get pages => <DocsPage>[for (final tab in tabs) ...tab.pages];

  /// The repository path of the MDX file of [page].
  ///
  /// A route that other routes continue, such as `/app` for `/app/provider`,
  /// is written as the `index.mdx` of its folder, like `/` is
  /// `docs/index.mdx`.
  String fileOf(DocsPage page) {
    if (page.route == '/') return '$folder/index.mdx';
    final isFolder = pages.any((other) => other.route.startsWith('${page.route}/'));
    return isFolder ? '$folder${page.route}/index.mdx' : '$folder${page.route}.mdx';
  }

  /// The page that holds the whole of [source], or the first page made from
  /// it, or null when no page is made from it.
  DocsPage? pageOf(String source) {
    final fromSource = <DocsPage>[
      for (final page in pages)
        if (page.source == source) page,
    ];
    if (fromSource.isEmpty) return null;
    return fromSource.firstWhere((page) => page.section == null, orElse: () => fromSource.first);
  }

  /// The URL of [path], a file or a folder of the repository, on GitHub.
  String githubUrl(String path, {required bool folder}) =>
      'https://github.com/$repository/${folder ? 'tree' : 'blob'}/$branch/$path';

  /// The text of `docs.json`: the name, the tabs, the sidebar and the
  /// redirects of the tabs that open no page of their own.
  String get config {
    final routes = <String>[for (final page in pages) page.route];
    final json = <String, Object>{
      r'$schema': 'https://docs.page/schema.json',
      'name': name,
      'description': description,
      'social': <String, String>{'github': repository},
      'tabs': <Map<String, String>>[
        for (final tab in tabs) <String, String>{'id': tab.id, 'title': tab.title, 'href': tab.href},
      ],
      'sidebar': <Map<String, Object>>[
        for (final tab in tabs)
          for (final group in tab.groups)
            <String, Object>{
              'group': group.title,
              'tab': tab.id,
              'pages': <Map<String, String>>[
                for (final page in group.pages) <String, String>{'title': page.title, 'href': page.route},
              ],
            },
      ],
      'redirects': <String, String>{
        for (final tab in tabs)
          if (!routes.contains(tab.href) && tab.pages.isNotEmpty) tab.href: tab.pages.first.route,
      },
    };
    return '${const JsonEncoder.withIndent('  ').convert(json)}\n';
  }
}
