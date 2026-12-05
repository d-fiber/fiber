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
import 'package:caleb_ci/src/repository.dart';

/// Checks that every hand-written Dart file starts with the Fiber copyright
/// header, followed by a blank line.
///
/// The header is compared character for character with
/// `tool/ci/data/fiber_header.txt`, so a changed year or a reflowed line is a
/// finding. Generated files must not carry it and are skipped.
final class HeaderCheck implements RepositoryCheck {
  /// The repository path of the reference header.
  static const String referencePath = 'tool/ci/data/fiber_header.txt';

  /// The exact header, ending with a line break.
  final String header;

  /// A check against [header], the exact text of the copyright comment with
  /// its last line break.
  HeaderCheck(String header) : header = header.replaceAll('\r\n', '\n');

  @override
  String get name => 'Fiber header';

  @override
  List<Finding> run(Repository repository) => <Finding>[
    for (final path in repository.files())
      if (path.endsWith('.dart'))
        ...check(path: path, source: repository.read(path)),
  ];

  /// The findings of the file at [path], whose text is [source].
  List<Finding> check({required String path, required String source}) {
    if (isGeneratedDart(path: path, source: source)) return const <Finding>[];
    if (!source.startsWith(header)) {
      return <Finding>[
        Finding(
          path: path,
          line: 1,
          message:
              'does not start with the exact Fiber copyright header '
              '($referencePath).',
        ),
      ];
    }
    final rest = source.substring(header.length);
    if (rest.isNotEmpty && !rest.startsWith('\n')) {
      final line = '\n'.allMatches(header).length + 1;
      return <Finding>[
        Finding(
          path: path,
          line: line,
          message: 'the Fiber header must be followed by a blank line.',
        ),
      ];
    }
    return const <Finding>[];
  }
}
