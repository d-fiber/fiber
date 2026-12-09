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

/// One line of a Markdown source, with its number in the source.
final class SourceLine {
  /// The line in the source, from 1, to point a finding at it.
  final int number;

  /// The text of the line, without its line break.
  final String text;

  /// Whether the line is part of a fenced code block, its fences included.
  final bool fenced;

  /// The line [number] of a source, whose text is [text].
  const SourceLine({required this.number, required this.text, this.fenced = false});
}

/// A Markdown file of the repository, read as the body of a docs.page page.
///
/// GitHub renders the file as Markdown, while docs.page compiles a page as
/// MDX, where `<` and `{` start a component or an expression. The body keeps
/// the code blocks as they are and escapes the rest, so the page reads like
/// the file on GitHub.
///
/// ```dart
/// final file = MarkdownFile('# provider\n\nprovider is the state management of Fiber apps.\n');
/// file.titles; // []
/// file.lines(); // the line of the paragraph, without the title
/// ```
final class MarkdownFile {
  /// Every line of the file.
  final List<SourceLine> all;

  /// The file whose text is [text].
  factory MarkdownFile(String text) {
    final raw = text.replaceAll('\r\n', '\n').split('\n');
    if (raw.isNotEmpty && raw.last.isEmpty) raw.removeLast();
    final lines = <SourceLine>[];
    String? fence;
    for (var index = 0; index < raw.length; index++) {
      final line = raw[index];
      final marker = _fence.firstMatch(line)?.group(1);
      var fenced = fence != null;
      if (fence == null && marker != null) {
        fence = marker;
        fenced = true;
      } else if (fence != null && marker != null && marker.startsWith(fence) && line.trim() == marker) {
        fence = null;
      }
      lines.add(SourceLine(number: index + 1, text: line, fenced: fenced));
    }
    return MarkdownFile._(lines);
  }

  MarkdownFile._(this.all);

  static final RegExp _fence = RegExp(r'^\s*(`{3,}|~{3,})');
  static final RegExp _heading = RegExp('^(#{1,6}) ');

  /// The titles of the `##` sections, in the order of the file.
  List<String> get titles => <String>[
    for (final line in all)
      if (!line.fenced && line.text.startsWith('## ')) line.text.substring(3).trim(),
  ];

  /// The lines of the page, without the `#` title of the file, which the page
  /// shows from its frontmatter.
  ///
  /// With a [section], only the lines of that `##` section are kept, without
  /// its own title, and every heading inside moves up one level so that the
  /// section reads as a page. Otherwise the sections titled in [omitted] are
  /// left out. The blank lines at both ends are removed.
  List<SourceLine> lines({String? section, List<String> omitted = const <String>[]}) {
    final kept = <SourceLine>[];
    String? current;
    var titleSeen = false;
    for (final line in all) {
      final heading = line.fenced ? null : _heading.firstMatch(line.text)?.group(1);
      if (heading == '#' && !titleSeen) {
        titleSeen = true;
        continue;
      }
      if (heading == '#' || heading == '##') {
        current = heading == '##' ? line.text.substring(3).trim() : null;
        if (section != null && current == section) continue;
      }
      if (section != null) {
        if (current != section) continue;
        kept.add(
          heading != null && heading.length > 2 ? SourceLine(number: line.number, text: line.text.substring(1)) : line,
        );
      } else if (current == null || !omitted.contains(current)) {
        kept.add(line);
      }
    }
    var start = 0;
    var end = kept.length;
    while (start < end && kept[start].text.trim().isEmpty) {
      start++;
    }
    while (end > start && kept[end - 1].text.trim().isEmpty) {
      end--;
    }
    return kept.sublist(start, end);
  }
}

/// The first sentence of the first paragraph of prose in [lines], as plain
/// text, for the description of a page.
///
/// Tables, lists, quotes, headings and code are skipped, and the links keep
/// only their text. It is empty when [lines] hold no prose.
String describe(List<SourceLine> lines) {
  final paragraph = <String>[];
  for (final line in lines) {
    final text = line.text.trim();
    if (text.isEmpty || line.fenced) {
      if (paragraph.isNotEmpty) break;
      continue;
    }
    if (paragraph.isEmpty && RegExp(r'^([#|>*<!-]|\d+\.)').hasMatch(text)) continue;
    paragraph.add(text);
  }
  final plain = paragraph
      .join(' ')
      .replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (match) => match.group(1)!)
      .replaceAll('`', '')
      .replaceAll('**', '')
      .replaceAll(RegExp(r'\s+'), ' ');
  final sentence = RegExp(r'^(.*?[.!?])(?=\s|$)').firstMatch(plain);
  return sentence?.group(1) ?? plain;
}

/// The MDX of [lines], whose links go through [link].
///
/// Outside code, `[text](target)` gets the target [link] returns for it and
/// the line it is on, an autolink `<https://...>` becomes a Markdown link,
/// and `<`, `{` and `}` are escaped, since MDX reads them as a component or
/// an expression. Code blocks and code spans, which may continue on the next
/// line, are left as they are.
String toMdx({required List<SourceLine> lines, required String Function(String target, int line) link}) {
  final buffer = StringBuffer();
  var openTicks = 0;
  for (final line in lines) {
    if (line.fenced) {
      buffer.writeln(line.text);
      openTicks = 0;
      continue;
    }
    if (line.text.trim().isEmpty) openTicks = 0;
    final text = line.text;
    var position = 0;
    for (final ticks in RegExp('`+').allMatches(text)) {
      final length = ticks.end - ticks.start;
      if (openTicks == 0) {
        buffer
          ..write(_escape(text: text.substring(position, ticks.start), line: line.number, link: link))
          ..write(ticks.group(0));
        openTicks = length;
        position = ticks.end;
      } else if (length == openTicks) {
        buffer.write(text.substring(position, ticks.end));
        openTicks = 0;
        position = ticks.end;
      }
    }
    final rest = text.substring(position);
    buffer.writeln(openTicks == 0 ? _escape(text: rest, line: line.number, link: link) : rest);
  }
  return buffer.toString();
}

final RegExp _inline = RegExp(r'\]\(([^)\s]+)\)|<(https?://[^>\s]+)>|[<{}]');

String _escape({required String text, required int line, required String Function(String target, int line) link}) =>
    text.replaceAllMapped(_inline, (match) {
      final target = match.group(1);
      if (target != null) return '](${link(target, line)})';
      final url = match.group(2);
      if (url != null) return '[$url]($url)';
      return '\\${match.group(0)}';
    });
