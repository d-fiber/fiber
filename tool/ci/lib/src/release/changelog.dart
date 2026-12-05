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

/// A `CHANGELOG.md` whose sections start with a `## <version>` heading.
///
/// The heading may hold more than the version: `## 1.0.1`, `## [1.0.1]` and
/// `## 1.0.1 - 2026-11-28` all give `1.0.1`.
///
/// ```dart
/// final changelog = Changelog('## 1.0.1\n\n- Fixes the router.\n\n## 1.0.0\n');
/// changelog.latestVersion; // 1.0.1
/// changelog.section('1.0.1'); // - Fixes the router.
/// ```
final class Changelog {
  final List<String> _lines;
  static final RegExp _version = RegExp(
    r'\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?',
  );

  /// The changelog whose text is [source].
  Changelog(String source)
    : _lines = source.replaceAll('\r\n', '\n').split('\n');

  /// The version of the first `## ` heading, or null when there is none.
  String? get latestVersion => latestHeading?.version;

  /// The first `## ` heading that holds a version, or null.
  ChangelogHeading? get latestHeading {
    for (var index = 0; index < _lines.length; index++) {
      final heading = _headingAt(index);
      if (heading != null) return heading;
    }
    return null;
  }

  /// The text under the heading of [version], without the heading, trimmed,
  /// or null when no heading holds [version].
  String? section(String version) {
    for (var index = 0; index < _lines.length; index++) {
      if (_headingAt(index)?.version != version) continue;
      final body = <String>[];
      for (var next = index + 1; next < _lines.length; next++) {
        if (_lines[next].startsWith('## ')) break;
        body.add(_lines[next]);
      }
      return body.join('\n').trim();
    }
    return null;
  }

  ChangelogHeading? _headingAt(int index) {
    final line = _lines[index];
    if (!line.startsWith('## ')) return null;
    final match = _version.firstMatch(line);
    if (match == null) return null;
    return ChangelogHeading(version: match.group(0)!, line: index + 1);
  }
}

/// A `## <version>` heading of a changelog.
final class ChangelogHeading {
  /// The version the heading names.
  final String version;

  /// The line of the heading, from 1.
  final int line;

  /// The heading of [version], at [line].
  const ChangelogHeading({required this.version, required this.line});
}
