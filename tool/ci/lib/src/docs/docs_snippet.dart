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

/// A complete file of a services package, written in a page of the docs
/// site, that the analysis checks as it is.
///
/// A `dart` code block is a complete file when its first line names the path
/// of the file in the package, relative to its root:
///
/// ````md
/// ```dart
/// // file: lib/src/tasks/task_service.dart
/// import 'package:fiber_app_services/fiber_app_services.dart';
/// ```
/// ````
///
/// Every other `dart` block is a fragment, which the analysis leaves alone:
/// a line out of a file, or a form that the rules refuse, shown on purpose.
///
/// ```dart
/// final snippets = DocsSnippet.parse(page: 'docs/services/index.mdx', text: text);
/// snippets.single.path; // lib/src/tasks/task_service.dart
/// ```
final class DocsSnippet {
  /// The page the block is written in, relative to the repository root.
  final String page;

  /// The line of the page, from 1, of the first line of [code].
  final int line;

  /// The path of the file in the package, such as
  /// `lib/src/tasks/task_service.dart`.
  final String path;

  /// The text of the file: the lines of the block after the line that names
  /// [path].
  final String code;

  /// The file [path] of [code], written at [line] of [page].
  const DocsSnippet({required this.page, required this.line, required this.path, required this.code});

  /// The complete files written in [text], the page [page], in their order.
  static List<DocsSnippet> parse({required String page, required String text}) {
    final lines = text.replaceAll('\r\n', '\n').split('\n');
    final snippets = <DocsSnippet>[];
    for (var index = 0; index < lines.length; index++) {
      final open = _open.firstMatch(lines[index]);
      if (open == null) continue;
      final fence = open.group(1)!;
      final language = open.group(2)!.trim().split(RegExp(r'\s+')).first;
      final end = _endOf(lines: lines, fence: fence, from: index + 1);
      final body = lines.sublist(index + 1, end);
      final path = language == 'dart' && body.isNotEmpty ? _marker.firstMatch(body.first)?.group(1) : null;
      if (path != null) {
        snippets.add(
          DocsSnippet(page: page, line: index + 3, path: path, code: '${body.skip(1).join('\n').trimRight()}\n'),
        );
      }
      index = end;
    }
    return snippets;
  }

  /// What is wrong with the path of this file, or null when nothing is: it is
  /// a Dart file in `lib/` or `test/`, and stays inside the package.
  String? get pathProblem {
    final segments = path.split('/');
    if (!path.endsWith('.dart')) return 'The file $path is not a Dart file.';
    if (segments.contains('..') || segments.contains('.') || segments.contains('')) {
      return 'The file $path leaves the package or is not a plain relative path.';
    }
    if (segments.first != 'lib' && segments.first != 'test') return 'The file $path is neither in lib/ nor in test/.';
    return null;
  }

  static int _endOf({required List<String> lines, required String fence, required int from}) {
    for (var index = from; index < lines.length; index++) {
      final line = lines[index].trim();
      if (line.startsWith(fence) && line.replaceAll(fence[0], '').isEmpty) return index;
    }
    return lines.length;
  }

  static final RegExp _open = RegExp(r'^\s*(`{3,}|~{3,})(.*)$');
  static final RegExp _marker = RegExp(r'^\s*//\s*file:\s*(\S+)\s*$');
}
