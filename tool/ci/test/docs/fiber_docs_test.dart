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

import 'package:caleb_ci/src/docs/docs_build.dart';
import 'package:caleb_ci/src/docs/fiber_docs.dart';
import 'package:caleb_ci/src/docs/markdown_file.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:test/test.dart';

void main() {
  final repository = Repository.locate();
  final build = DocsBuild.of(site: fiberDocs, repository: repository);
  final routes = <String>[for (final page in fiberDocs.pages) page.route];
  final github = 'https://github.com/${fiberDocs.repository}/';

  test('every source of the site exists and links only to what exists', () {
    // Arrange
    final problems = build.problems;

    // Act
    final messages = problems.map((problem) => problem.toString()).toList();

    // Assert
    expect(messages, isEmpty);
  });

  test('every link of a generated page resolves to a page, an anchor or a URL', () {
    // Arrange
    final targets = <String>[];
    for (final entry in build.files.entries) {
      if (!entry.key.endsWith('.mdx')) continue;
      final lines = MarkdownFile(entry.value).all;
      toMdx(
        lines: lines,
        link: (target, line) {
          targets.add(target);
          return target;
        },
      );
    }

    // Act
    final unresolved = <String>[
      for (final target in targets)
        if (!target.startsWith('#') && !target.startsWith('https://') && !routes.contains(target.split('#').first))
          target,
    ];

    // Assert
    expect(targets, isNotEmpty);
    expect(unresolved, isEmpty);
  });

  test('a link to the repository points at a file or a folder that exists', () {
    // Arrange
    final urls = <String>[
      for (final text in build.files.values)
        for (final match in RegExp(r'\]\((https://github\.com/[^)\s]+)\)').allMatches(text)) match.group(1)!,
    ];

    // Act
    final missing = <String>[
      for (final url in urls)
        if (url.startsWith(github))
          if (!_exists(repository: repository, url: url.substring(github.length).split('#').first)) url,
    ];

    // Assert
    expect(missing, isEmpty);
  });

  test('every guide for the users is a page, and no internals guide is', () {
    // Arrange
    final guides = <String>[
      for (final path in repository.files())
        if (RegExp(r'^fiber/(app|services)/doc/[^/]+\.md$').hasMatch(path)) path,
    ];

    // Act
    final sources = <String>[for (final page in fiberDocs.pages) page.source];

    // Assert
    for (final guide in guides) {
      expect(sources.contains(guide), !guide.endsWith('/internals.md'), reason: guide);
    }
    expect(sources.where((source) => source.endsWith('internals.md')), isEmpty);
  });
}

bool _exists({required Repository repository, required String url}) {
  final slash = url.indexOf('/', url.indexOf('/') + 1);
  final path = url.substring(slash + 1);
  return url.startsWith('blob/') ? repository.isFile(path) : repository.isDirectory(path);
}
