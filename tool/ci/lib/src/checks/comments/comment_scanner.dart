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

/// A reader that finds the comments of one language in a source text.
///
/// Each scanner skips what only looks like a comment: `//` in a string such
/// as `"https://pub.dev"`, `#` in a quoted YAML value, `#include` in C. It
/// returns the lines where a comment starts, from 1, sorted and without
/// duplicates.
// ignore: one_member_abstracts
abstract interface class CommentScanner {
  /// The lines of [source] where a comment starts.
  List<int> commentLines(String source);
}

/// The comments of the languages that use `//` and `/* */`: Kotlin, Java,
/// Swift, C, C++, Objective-C, Gradle and JSON with comments.
///
/// The options tell which strings the language has, so that a `//` inside
/// them is not taken for a comment.
final class SlashCommentScanner implements CommentScanner {
  /// Whether `'...'` is a character or a string (Kotlin, Java, C, Groovy).
  final bool characterLiterals;

  /// Whether `"""..."""` is a multi-line string (Kotlin, Swift, Groovy).
  final bool tripleQuotes;

  /// Whether `'''...'''` is a multi-line string (Groovy).
  final bool singleTripleQuotes;

  /// Whether `/* /* */ */` nests (Kotlin, Swift).
  final bool nestedBlockComments;

  /// Whether `#"..."#` is a raw string (Swift).
  final bool swiftRawStrings;

  /// Whether `R"(...)"` is a raw string (C++).
  final bool cppRawStrings;

  /// Whether `#include <...>` and `#import <...>` hold a path that may contain
  /// slashes (C, C++, Objective-C).
  final bool preprocessor;
  static final RegExp _include = RegExp(r'#\s*(include|import)\s*<[^>\n]*>');
  static final RegExp _identifier = RegExp('[A-Za-z0-9_]');

  /// A scanner for a language with the given strings.
  const SlashCommentScanner({
    this.characterLiterals = true,
    this.tripleQuotes = false,
    this.singleTripleQuotes = false,
    this.nestedBlockComments = false,
    this.swiftRawStrings = false,
    this.cppRawStrings = false,
    this.preprocessor = false,
  });

  @override
  List<int> commentLines(String source) {
    final cursor = _Cursor(source);
    final lines = <int>{};
    var atLineStart = true;
    while (!cursor.isDone) {
      final char = cursor.current;
      if (char == '\n') {
        cursor.advance();
        atLineStart = true;
        continue;
      }
      if (char == ' ' || char == '\t' || char == '\r') {
        cursor.advance();
        continue;
      }
      if (preprocessor && atLineStart && char == '#') {
        final include = _include.matchAsPrefix(source, cursor.index);
        if (include != null) {
          cursor.moveTo(include.end);
          atLineStart = false;
          continue;
        }
      }
      atLineStart = false;
      if (cursor.startsWith('//')) {
        lines.add(cursor.line);
        cursor.skipToLineEnd();
      } else if (cursor.startsWith('/*')) {
        lines.add(cursor.line);
        _skipBlockComment(cursor);
      } else if (tripleQuotes && cursor.startsWith('"""')) {
        cursor
          ..advance(3)
          ..skipPast('"""');
      } else if (singleTripleQuotes && cursor.startsWith("'''")) {
        cursor
          ..advance(3)
          ..skipPast("'''");
      } else if (swiftRawStrings && char == '#' && _isSwiftRawString(cursor)) {
        _skipSwiftRawString(cursor);
      } else if (cppRawStrings && char == 'R' && _isCppRawString(cursor)) {
        _skipCppRawString(cursor);
      } else if (char == '"') {
        _skipQuoted(cursor: cursor, quote: '"');
      } else if (characterLiterals && char == "'") {
        if (_isDigitSeparator(cursor)) {
          cursor.advance();
        } else {
          _skipQuoted(cursor: cursor, quote: "'");
        }
      } else {
        cursor.advance();
      }
    }
    return lines.toList()..sort();
  }

  void _skipBlockComment(_Cursor cursor) {
    cursor.advance(2);
    var depth = 1;
    while (!cursor.isDone && depth > 0) {
      if (cursor.startsWith('*/')) {
        depth--;
        cursor.advance(2);
      } else if (nestedBlockComments && cursor.startsWith('/*')) {
        depth++;
        cursor.advance(2);
      } else {
        cursor.advance();
      }
    }
  }

  static void _skipQuoted({required _Cursor cursor, required String quote}) {
    cursor.advance();
    while (!cursor.isDone) {
      final char = cursor.current;
      if (char == r'\') {
        cursor.advance(2);
      } else if (char == quote || char == '\n') {
        cursor.advance();
        return;
      } else {
        cursor.advance();
      }
    }
  }

  static bool _isSwiftRawString(_Cursor cursor) {
    var offset = 0;
    while (cursor.peek(offset) == '#') {
      offset++;
    }
    return cursor.peek(offset) == '"';
  }

  static void _skipSwiftRawString(_Cursor cursor) {
    var hashes = 0;
    while (cursor.current == '#') {
      hashes++;
      cursor.advance();
    }
    final multiLine = cursor.startsWith('"""');
    final quote = multiLine ? '"""' : '"';
    cursor
      ..advance(quote.length)
      ..skipPast('$quote${'#' * hashes}');
  }

  static bool _isCppRawString(_Cursor cursor) {
    if (cursor.peek(1) != '"') return false;
    final before = cursor.peek(-1);
    if (before == null || !_identifier.hasMatch(before)) return true;
    final prefix = cursor.peek(-2);
    final isEncoding = before == 'L' || before == 'u' || before == 'U' || before == '8';
    return isEncoding && (prefix == null || !_identifier.hasMatch(prefix));
  }

  static void _skipCppRawString(_Cursor cursor) {
    cursor.advance(2);
    final delimiter = StringBuffer();
    while (!cursor.isDone && cursor.current != '(' && cursor.current != '\n') {
      delimiter.write(cursor.current);
      cursor.advance();
    }
    cursor
      ..advance()
      ..skipPast(')$delimiter"');
  }

  static bool _isDigitSeparator(_Cursor cursor) {
    final before = cursor.peek(-1);
    final after = cursor.peek(1);
    final hex = RegExp('[0-9A-Fa-f]');
    return before != null &&
        after != null &&
        RegExp('[0-9]').hasMatch(before) &&
        hex.hasMatch(after) &&
        cursor.peek(2) != "'";
  }
}

/// The comments of the languages that use `#`: CMake, Ruby (podspec,
/// Podfile), Java properties and `.gitignore`.
final class HashCommentScanner implements CommentScanner {
  /// The CMake scanner: `"..."` strings, `[[...]]` bracket arguments and
  /// `#[[...]]` bracket comments.
  static const HashCommentScanner cmake = HashCommentScanner(cmakeBrackets: true);

  /// The Ruby scanner, for podspecs and Podfiles: `"..."` and `'...'`.
  static const HashCommentScanner ruby = HashCommentScanner(quotes: <String>['"', "'"]);

  /// The properties scanner: a line whose first character is `#` or `!`.
  static const HashCommentScanner properties = HashCommentScanner(quotes: <String>[], lineCommentsOnly: true);

  /// The `.gitignore` scanner: a line whose first character is `#`; a line
  /// that starts with `!` is a pattern that brings a file back.
  static const HashCommentScanner gitignore = HashCommentScanner(
    quotes: <String>[],
    lineCommentsOnly: true,
    bangComments: false,
  );

  /// The characters that open and close a string.
  final List<String> quotes;

  /// Whether CMake bracket arguments and bracket comments exist.
  final bool cmakeBrackets;

  /// Whether a comment must start its line, as in a properties file.
  final bool lineCommentsOnly;

  /// Whether a line that starts with `!` is a comment too, when
  /// [lineCommentsOnly] is true.
  final bool bangComments;
  static final RegExp _bracketOpen = RegExp(r'\[(=*)\[');

  /// A scanner whose strings are delimited by [quotes].
  const HashCommentScanner({
    this.quotes = const <String>['"'],
    this.cmakeBrackets = false,
    this.lineCommentsOnly = false,
    this.bangComments = true,
  });

  @override
  List<int> commentLines(String source) {
    if (lineCommentsOnly) {
      final lines = source.split('\n');
      return <int>[
        for (var index = 0; index < lines.length; index++)
          if (lines[index].trimLeft().startsWith('#') || (bangComments && lines[index].trimLeft().startsWith('!')))
            index + 1,
      ];
    }
    final cursor = _Cursor(source);
    final lines = <int>{};
    while (!cursor.isDone) {
      final char = cursor.current;
      if (char == '#') {
        lines.add(cursor.line);
        final bracket = cmakeBrackets ? _bracketOpen.matchAsPrefix(source, cursor.index + 1) : null;
        if (bracket != null) {
          cursor
            ..moveTo(bracket.end)
            ..skipPast(']${bracket.group(1)}]');
        } else {
          cursor.skipToLineEnd();
        }
      } else if (cmakeBrackets && char == '[') {
        final bracket = _bracketOpen.matchAsPrefix(source, cursor.index);
        if (bracket != null) {
          cursor
            ..moveTo(bracket.end)
            ..skipPast(']${bracket.group(1)}]');
        } else {
          cursor.advance();
        }
      } else if (quotes.contains(char)) {
        cursor.advance();
        while (!cursor.isDone && cursor.current != char) {
          cursor.advance(cursor.current == r'\' ? 2 : 1);
        }
        cursor.advance();
      } else {
        cursor.advance();
      }
    }
    return lines.toList()..sort();
  }
}

/// The comments of XML files: `<!-- -->`, outside `<![CDATA[ ]]>` sections.
final class XmlCommentScanner implements CommentScanner {
  /// The XML scanner.
  const XmlCommentScanner();

  @override
  List<int> commentLines(String source) {
    final cursor = _Cursor(source);
    final lines = <int>{};
    while (!cursor.isDone) {
      if (cursor.startsWith('<![CDATA[')) {
        cursor.skipPast(']]>');
      } else if (cursor.startsWith('<!--')) {
        lines.add(cursor.line);
        cursor.skipPast('-->');
      } else {
        cursor.advance();
      }
    }
    return lines.toList()..sort();
  }
}

/// The comments of YAML files.
///
/// A `#` starts a comment at the start of a line or after a space or a tab,
/// outside a quoted value and outside the text of a block scalar (`run: |`).
/// So `url: https://example.com/#top`, `title: "a # b"` and a `#` inside a
/// shell script of a workflow are not comments.
final class YamlCommentScanner implements CommentScanner {
  static final RegExp _blockScalar = RegExp(r'(?:^|:\s+|-\s+|^---\s+)[|>][0-9+-]*$');
  static const String _flowOpeners = '[{,';
  static const String _indicators = ':-?';

  /// The YAML scanner.
  const YamlCommentScanner();

  @override
  List<int> commentLines(String source) {
    final lines = source.split('\n');
    final result = <int>[];
    int? blockThreshold;
    String? openQuote;
    for (var index = 0; index < lines.length; index++) {
      final text = lines[index];
      final indent = text.length - text.trimLeft().length;
      if (blockThreshold != null) {
        if (text.trim().isEmpty || indent > blockThreshold) continue;
        blockThreshold = null;
      }
      var quote = openQuote;
      var lastSignificant = '';
      int? commentStart;
      for (var column = 0; column < text.length; column++) {
        final char = text[column];
        if (quote == '"') {
          if (char == r'\') {
            column++;
          } else if (char == '"') {
            quote = null;
            lastSignificant = char;
          }
          continue;
        }
        if (quote == "'") {
          if (char == "'") {
            if (column + 1 < text.length && text[column + 1] == "'") {
              column++;
            } else {
              quote = null;
              lastSignificant = char;
            }
          }
          continue;
        }
        final afterSpace = column == 0 || text[column - 1] == ' ' || text[column - 1] == '\t';
        if (char == '#' && afterSpace) {
          commentStart = column;
          break;
        }
        if ((char == '"' || char == "'") &&
            (lastSignificant.isEmpty ||
                _flowOpeners.contains(lastSignificant) ||
                (_indicators.contains(lastSignificant) && afterSpace))) {
          quote = char;
          continue;
        }
        if (char != ' ' && char != '\t') {
          lastSignificant = char;
        }
      }
      openQuote = quote;
      if (commentStart != null) {
        result.add(index + 1);
      }
      final code = (commentStart == null ? text : text.substring(0, commentStart)).trimRight();
      if (quote == null && _blockScalar.hasMatch(code.trimLeft())) {
        blockThreshold = _keyColumn(code);
      }
    }
    return result;
  }

  static int _keyColumn(String code) {
    var column = code.length - code.trimLeft().length;
    var lastDash = column;
    while (code.startsWith('- ', column)) {
      lastDash = column;
      column += 2;
      while (column < code.length && code[column] == ' ') {
        column++;
      }
    }
    final rest = code.substring(column);
    final isSequenceItem = rest.startsWith('|') || rest.startsWith('>');
    return isSequenceItem ? lastDash : column;
  }
}

/// A position in a source text that tracks its line.
final class _Cursor {
  final String source;
  int index = 0;
  int line = 1;

  _Cursor(this.source);

  bool get isDone => index >= source.length;

  String get current => source[index];

  String? peek(int offset) {
    final position = index + offset;
    if (position < 0 || position >= source.length) return null;
    return source[position];
  }

  bool startsWith(String pattern) => source.startsWith(pattern, index);

  void advance([int count = 1]) {
    for (var step = 0; step < count && !isDone; step++) {
      if (source[index] == '\n') {
        line++;
      }
      index++;
    }
  }

  void moveTo(int target) {
    advance(target - index);
  }

  void skipToLineEnd() {
    while (!isDone && current != '\n') {
      index++;
    }
  }

  void skipPast(String pattern) {
    final end = source.indexOf(pattern, index);
    moveTo(end == -1 ? source.length : end + pattern.length);
  }
}
