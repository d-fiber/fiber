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

/// A link of a page, with the line it is on.
final class DocsLink {
  /// The line in the page, from 1.
  final int line;

  /// The target, as written between the parentheses, such as `/app#usage`.
  final String target;

  /// The link to [target] at [line].
  const DocsLink({required this.line, required this.target});
}

/// An MDX page of the docs site, read for what the check needs: its
/// frontmatter, its links and the anchors of its headings.
///
/// The code blocks and the code spans are left out, since what looks like a
/// link or a heading there is code.
///
/// ```dart
/// final page = DocsPage.parse('---\ntitle: "log"\ndescription: "Logs."\n---\n\n## Usage\n\nSee [env](/data/env).\n');
/// page.frontmatter['title']; // log
/// page.anchors; // [usage]
/// page.links.single.target; // /data/env
/// ```
final class DocsPage {
  /// The fields of the frontmatter, with their quotes removed. It is empty
  /// when the page has no frontmatter.
  final Map<String, String> frontmatter;

  /// The Markdown links, in the order of the page.
  final List<DocsLink> links;

  /// The anchor of each heading, as docs.page writes it in the URL.
  final List<String> anchors;

  /// A page made of [frontmatter], [links] and [anchors].
  const DocsPage({required this.frontmatter, required this.links, required this.anchors});

  /// The page whose text is [text].
  factory DocsPage.parse(String text) {
    final lines = text.replaceAll('\r\n', '\n').split('\n');
    final frontmatter = <String, String>{};
    var start = 0;
    if (lines.isNotEmpty && lines.first.trim() == '---') {
      final end = lines.indexWhere((line) => line.trim() == '---', 1);
      if (end > 0) {
        for (final line in lines.sublist(1, end)) {
          final colon = line.indexOf(':');
          if (colon > 0) frontmatter[line.substring(0, colon).trim()] = _unquote(line.substring(colon + 1).trim());
        }
        start = end + 1;
      }
    }
    final links = <DocsLink>[];
    final anchors = <String>[];
    String? fence;
    for (var index = start; index < lines.length; index++) {
      final line = lines[index];
      final marker = _fence.firstMatch(line)?.group(1);
      if (fence != null) {
        if (marker != null && marker.startsWith(fence) && line.trim() == marker) fence = null;
        continue;
      }
      if (marker != null) {
        fence = marker;
        continue;
      }
      final prose = line.replaceAll(_codeSpan, '``');
      final heading = _heading.firstMatch(line)?.group(1);
      if (heading != null) anchors.add(_unique(slug(heading), anchors));
      for (final match in _link.allMatches(prose)) {
        links.add(DocsLink(line: index + 1, target: match.group(1)!));
      }
    }
    return DocsPage(frontmatter: frontmatter, links: links, anchors: anchors);
  }

  static final RegExp _fence = RegExp(r'^\s*(`{3,}|~{3,})');
  static final RegExp _heading = RegExp(r'^#{1,6}\s+(.*?)\s*#*\s*$');
  static final RegExp _codeSpan = RegExp(r'(`+)(?:(?!\1).)+?\1');
  static final RegExp _link = RegExp(r'\]\(<?([^)\s>]+)>?(?:\s+"[^"]*")?\)');

  static String _unquote(String value) {
    if (value.length >= 2 && (value.startsWith('"') && value.endsWith('"'))) {
      return value.substring(1, value.length - 1).replaceAll(r'\"', '"');
    }
    if (value.length >= 2 && value.startsWith("'") && value.endsWith("'")) return value.substring(1, value.length - 1);
    return value;
  }

  static String _unique(String anchor, List<String> taken) {
    if (!taken.contains(anchor)) return anchor;
    var count = 1;
    while (taken.contains('$anchor-$count')) {
      count++;
    }
    return '$anchor-$count';
  }
}

/// The anchor of a heading whose text is [heading], as GitHub and docs.page
/// write it: the text of its links and code in lower case, without
/// punctuation, its spaces turned into hyphens.
///
/// ```dart
/// slug('Another language than the app's'); // another-language-than-the-apps
/// slug('Builders & notifiers'); // builders--notifiers
/// ```
String slug(String heading) => heading
    .replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (match) => match.group(1)!)
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}\p{M} _-]', unicode: true), '')
    .replaceAll(' ', '-');
