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

import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/docs/docs_page.dart';
import 'package:caleb_ci/src/docs/docs_site.dart';
import 'package:caleb_ci/src/repository.dart';

/// Checks the docs.page site, written by hand in `docs.json` and `docs/`.
///
/// docs.page publishes the committed files as they are, so this check is what
/// stands between a typo and a broken page:
///
/// - every page of the sidebar of `docs.json` has its MDX file, and every MDX
///   file of `docs/` is a page of the sidebar;
/// - every tab and every redirect opens a page;
/// - every page has a `title` and a `description` in its frontmatter;
/// - every link of a page opens a page of the site, and its anchor a heading
///   of that page, or a file or folder of the repository on GitHub; a relative
///   link is refused, since docs.page would resolve it against the route;
/// - every link to the site written in a Markdown or Dart file of the
///   repository, such as a README or a doc comment, opens a page and its
///   anchor.
final class DocsCheck implements RepositoryCheck {
  /// The check of the site of the repository.
  const DocsCheck();

  @override
  String get name => 'Docs site';

  @override
  List<Finding> run(Repository repository) {
    if (!repository.isFile(DocsSite.configPath)) {
      return const <Finding>[Finding(path: DocsSite.configPath, message: 'is missing.')];
    }
    final DocsSite site;
    try {
      site = DocsSite.parse(repository.read(DocsSite.configPath));
    } on FormatException catch (error) {
      return <Finding>[Finding(path: DocsSite.configPath, message: 'cannot be read: ${error.message}')];
    }
    final findings = <Finding>[];
    final files = repository.files();
    final pages = <String, DocsPage>{};
    final listed = <String>[];
    for (final route in site.routes) {
      if (listed.contains(route)) {
        findings.add(Finding(path: DocsSite.configPath, message: 'lists the page $route twice.'));
        continue;
      }
      listed.add(route);
      final file = DocsSite.filesOf(route).where(files.contains).firstOrNull;
      if (file == null) {
        findings.add(
          Finding(
            path: DocsSite.configPath,
            message: 'lists the page $route, but ${DocsSite.filesOf(route).join(' and ')} do not exist.',
          ),
        );
      } else {
        pages[route] = DocsPage.parse(repository.read(file));
      }
    }
    for (final href in site.tabs) {
      if (!site.opens(href)) {
        findings.add(Finding(path: DocsSite.configPath, message: 'has a tab on $href, which opens no page.'));
      }
    }
    for (final entry in site.redirects.entries) {
      if (!site.routes.contains(entry.value)) {
        findings.add(
          Finding(path: DocsSite.configPath, message: 'redirects ${entry.key} to ${entry.value}, which is not a page.'),
        );
      }
    }
    for (final file in files) {
      if (!file.startsWith('${DocsSite.folder}/')) continue;
      final route = DocsSite.routeOf(file);
      if (route == null) {
        if (file.endsWith('.md')) {
          findings.add(Finding(path: file, message: 'is Markdown: docs.page reads the pages from .mdx files.'));
        }
        continue;
      }
      if (!site.routes.contains(route)) {
        findings.add(Finding(path: file, message: 'is not listed in the sidebar of ${DocsSite.configPath}.'));
        continue;
      }
      final page = pages[route] ?? DocsPage.parse(repository.read(file));
      for (final field in <String>['title', 'description']) {
        if ((page.frontmatter[field] ?? '').isEmpty) {
          findings.add(Finding(path: file, line: 1, message: 'has no $field in its frontmatter.'));
        }
      }
      for (final link in page.links) {
        final problem = _problem(target: link.target, page: page, site: site, pages: pages, repository: repository);
        if (problem != null) findings.add(Finding(path: file, line: link.line, message: problem));
      }
    }
    for (final file in files) {
      if (file.startsWith('${DocsSite.folder}/') || !(file.endsWith('.md') || file.endsWith('.dart'))) continue;
      final lines = repository.read(file).split('\n');
      for (var index = 0; index < lines.length; index++) {
        for (final match in _siteUrl.allMatches(lines[index])) {
          final route = match.group(1)!.isEmpty ? '/' : match.group(1)!;
          final problem = _routeProblem(route: route, anchor: match.group(2), site: site, pages: pages);
          if (problem != null) findings.add(Finding(path: file, line: index + 1, message: problem));
        }
      }
    }
    return findings;
  }

  static final RegExp _scheme = RegExp('^[a-zA-Z][a-zA-Z0-9+.-]*:');
  static final RegExp _github = RegExp('^([A-Za-z0-9_.-]+)/(blob|tree)/main/([^#?]+)');
  static final RegExp _siteUrl = RegExp(
    '${RegExp.escape(DocsSite.url)}((?:/[A-Za-z0-9._-]+)*)/?(?:#([A-Za-z0-9_-]+))?(?![A-Za-z0-9_~/-])',
  );

  /// What is wrong with a link to [target] in [page], or null when it opens
  /// something.
  static String? _problem({
    required String target,
    required DocsPage page,
    required DocsSite site,
    required Map<String, DocsPage> pages,
    required Repository repository,
  }) {
    if (target.startsWith('#')) {
      final anchor = target.substring(1);
      return page.anchors.contains(anchor) ? null : 'links to $target, which is no heading of the page.';
    }
    if (target.startsWith('/')) {
      final hash = target.indexOf('#');
      final route = hash < 0 ? target : target.substring(0, hash);
      return _routeProblem(
        route: route.length > 1 && route.endsWith('/') ? route.substring(0, route.length - 1) : route,
        anchor: hash < 0 ? null : target.substring(hash + 1),
        site: site,
        pages: pages,
      );
    }
    if (target.startsWith(DocsSite.githubUrl)) {
      final match = _github.firstMatch(target.substring(DocsSite.githubUrl.length));
      if (match == null) return null;
      final folder = _folderOf(match.group(1)!);
      if (folder == null) return null;
      final path = Uri.decodeComponent(match.group(3)!);
      final inRepository = path.endsWith('/') ? path.substring(0, path.length - 1) : path;
      final trimmed = folder.isEmpty ? inRepository : '$folder/$inRepository';
      final isExisting = match.group(2) == 'blob' ? repository.isFile(trimmed) : repository.isDirectory(trimmed);
      return isExisting ? null : 'links to $target, but $trimmed does not exist.';
    }
    if (_scheme.hasMatch(target)) return null;
    return 'links to $target: use the route of a page, or the GitHub URL of a file.';
  }

  /// The folder the repository [name] of Fiber is read at: this one at the
  /// root, a package at the folder it is mounted at, or null for a
  /// repository the checks do not read, such as a published package.
  static String? _folderOf(String name) {
    if (name == 'fiber') return '';
    for (final MapEntry(key: folder, value: clone) in Repository.packageClones.entries) {
      if (clone == name) return folder;
    }
    return null;
  }

  /// What is wrong with a link to [route] and its [anchor], or null when it
  /// opens a page and, when given, a heading of it.
  static String? _routeProblem({
    required String route,
    required String? anchor,
    required DocsSite site,
    required Map<String, DocsPage> pages,
  }) {
    final link = anchor == null ? route : '$route#$anchor';
    if (!site.opens(route)) return 'links to $link, which is no page of the site.';
    final page = pages[route];
    if (anchor == null || page == null || page.anchors.contains(anchor)) return null;
    return 'links to $link, which is no heading of $route.';
  }
}
