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

/// The configuration of the docs.page site, read from `docs.json`: its tabs,
/// the pages of its sidebar and its redirects.
///
/// The site has no other list of pages: a page of `docs/` that the sidebar
/// does not name is never shown, and a sidebar entry without its page opens
/// an error.
///
/// ```dart
/// final site = DocsSite.parse(repository.read(DocsSite.configPath));
/// site.routes; // ['/', '/getting-started', '/app', ...]
/// DocsSite.filesOf('/app'); // ['docs/app.mdx', 'docs/app/index.mdx']
/// ```
final class DocsSite {
  /// The routes of the pages of the sidebar, in its order, such as `/` or
  /// `/app/provider`.
  final List<String> routes;

  /// The `href` of each tab, in the order of the header.
  final List<String> tabs;

  /// The routes that open another route, mapped to that route.
  final Map<String, String> redirects;

  /// A site whose sidebar lists [routes].
  const DocsSite({required this.routes, this.tabs = const <String>[], this.redirects = const <String, String>{}});

  /// The site described by [json], the text of `docs.json`.
  ///
  /// Throws a [FormatException] when the text is not a JSON object or a page
  /// of the sidebar has no `href`.
  factory DocsSite.parse(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, Object?>) throw const FormatException('it is not a JSON object.');
    final routes = <String>[];
    for (final group in _objects(decoded['sidebar'])) {
      for (final page in _objects(group['pages'])) {
        final href = page['href'];
        if (href is! String) throw const FormatException('a page of the sidebar has no href.');
        routes.add(href);
      }
    }
    final redirects = decoded['redirects'];
    return DocsSite(
      routes: routes,
      tabs: <String>[
        for (final tab in _objects(decoded['tabs']))
          if (tab['href'] case final String href) href,
      ],
      redirects: <String, String>{
        if (redirects is Map<String, Object?>)
          for (final entry in redirects.entries)
            if (entry.value case final String target) entry.key: target,
      },
    );
  }

  /// The folder docs.page reads the pages from.
  static const String folder = 'docs';

  /// The configuration file docs.page reads at the repository root.
  static const String configPath = 'docs.json';

  /// The address of the site, which a route follows to open a page.
  static const String url = 'https://docs.page/d-fiber/fiber';

  /// The address of the repositories of Fiber on GitHub, which
  /// `<repository>/blob/main/<file>` or `<repository>/tree/main/<folder>`
  /// follows to open a file or a folder.
  static const String githubUrl = 'https://github.com/d-fiber/';

  /// The repository the checks read the files of, among those [githubUrl]
  /// leads to: this one. A link to another repository, such as a published
  /// package, is not checked.
  static const String repositoryName = 'fiber';

  /// The files docs.page may read the page of [route] from: `<route>.mdx`,
  /// or the `index.mdx` of the folder `<route>`, which is how `/` is
  /// `docs/index.mdx`.
  static List<String> filesOf(String route) {
    final path = route == '/' ? '' : route;
    return <String>[if (path.isNotEmpty) '$folder$path.mdx', '$folder$path/index.mdx'];
  }

  /// The route of the page written in [file], a path under [folder], or
  /// null when [file] is not an MDX page.
  static String? routeOf(String file) {
    if (!file.startsWith('$folder/') || !file.endsWith('.mdx')) return null;
    final path = file.substring(folder.length, file.length - '.mdx'.length);
    if (path == '/index') return '/';
    return path.endsWith('/index') ? path.substring(0, path.length - '/index'.length) : path;
  }

  /// Whether [route] opens something: a page of the sidebar or a redirect.
  bool opens(String route) => routes.contains(route) || redirects.containsKey(route);

  static List<Map<String, Object?>> _objects(Object? value) => <Map<String, Object?>>[
    if (value is List<Object?>)
      for (final item in value)
        if (item is Map<String, Object?>) item,
  ];
}
