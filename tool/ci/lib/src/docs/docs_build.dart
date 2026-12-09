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

import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/docs/docs_site.dart';
import 'package:caleb_ci/src/docs/markdown_file.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:path/path.dart' as p;

/// The files of a docs.page site, generated from the Markdown sources of a
/// repository, and what stopped some of them from being right.
///
/// ```dart
/// final build = DocsBuild.of(site: fiberDocs, repository: Repository.locate());
/// build.files['docs.json']; // the configuration of the site
/// build.files['docs/app/provider.mdx']; // the page of fiber/app/doc/provider.md
/// ```
final class DocsBuild {
  /// The text of each file, by its path from the repository root:
  /// `docs.json` and one MDX file of `docs/` per page.
  final Map<String, String> files;

  /// The places of the sources that the site cannot show as they are: a
  /// missing source or section, a link to nothing, a page outside its tab.
  final List<Finding> problems;

  /// A build made of [files] and [problems].
  const DocsBuild({required this.files, required this.problems});

  /// The build of [site] from the sources of [repository].
  ///
  /// A link between two sources becomes the route of the page of its target,
  /// and a link to any other file or folder of the repository, such as an
  /// example or an internals guide, becomes its URL on GitHub. A link that
  /// leads nowhere is a problem, and so is a page whose route is not under the
  /// `href` of its tab, which docs.page would show under another tab.
  factory DocsBuild.of({required DocsSite site, required Repository repository}) {
    final problems = <Finding>[];
    final files = <String, String>{DocsSite.configPath: site.config};
    final routes = <String>[];
    for (final tab in site.tabs) {
      for (final page in tab.pages) {
        if (routes.contains(page.route)) {
          problems.add(Finding(path: page.source, message: 'the route ${page.route} is used by two pages.'));
        }
        routes.add(page.route);
        if (tab.href != '/' && page.route != tab.href && !page.route.startsWith('${tab.href}/')) {
          problems.add(
            Finding(path: page.source, message: 'the route ${page.route} is not under ${tab.href}, its tab.'),
          );
        }
        final text = _page(site: site, page: page, repository: repository, problems: problems);
        if (text != null) files[site.fileOf(page)] = text;
      }
    }
    return DocsBuild(files: files, problems: problems);
  }

  static String? _page({
    required DocsSite site,
    required DocsPage page,
    required Repository repository,
    required List<Finding> problems,
  }) {
    if (!repository.isFile(page.source)) {
      problems.add(Finding(path: page.source, message: 'is the source of ${page.route}, but does not exist.'));
      return null;
    }
    final file = MarkdownFile(repository.read(page.source));
    for (final title in <String>[?page.section, ...page.omittedSections]) {
      if (!file.titles.contains(title)) {
        problems.add(Finding(path: page.source, message: 'has no section "## $title".'));
      }
    }
    final lines = file.lines(section: page.section, omitted: page.omittedSections);
    final body = toMdx(
      lines: lines,
      link: (target, line) =>
          _link(site: site, page: page, repository: repository, target: target, line: line, problems: problems),
    );
    return <String>[
      '---',
      'title: ${jsonEncode(page.title)}',
      'description: ${jsonEncode(describe(lines))}',
      '---',
      '',
      '{/* Generated from ${page.source} by tool/ci/bin/generate_docs.dart: edit the source, not this file. */}',
      '',
      body,
    ].join('\n');
  }

  static final RegExp _scheme = RegExp('^[a-zA-Z][a-zA-Z0-9+.-]*:');

  static String _link({
    required DocsSite site,
    required DocsPage page,
    required Repository repository,
    required String target,
    required int line,
    required List<Finding> problems,
  }) {
    if (target.startsWith('#') || _scheme.hasMatch(target)) return target;
    final hash = target.indexOf('#');
    final path = hash < 0 ? target : target.substring(0, hash);
    final fragment = hash < 0 ? '' : target.substring(hash);
    final resolved = p.posix.normalize(p.posix.join(p.posix.dirname(page.source), path));
    if (!resolved.startsWith('..')) {
      final linked = site.pageOf(resolved);
      if (linked != null) return '${linked.route}$fragment';
      if (repository.isFile(resolved)) return '${site.githubUrl(resolved, folder: false)}$fragment';
      if (repository.isDirectory(resolved)) return site.githubUrl(resolved, folder: true);
    }
    problems.add(
      Finding(
        path: page.source,
        line: line,
        message: 'links to $target, which is neither a page nor a repository file.',
      ),
    );
    return target;
  }
}
