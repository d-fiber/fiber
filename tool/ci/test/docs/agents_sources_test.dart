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

import 'package:caleb_ci/src/repository.dart';
import 'package:test/test.dart';

/// The parts of the docs that `fiber create` copies into the AGENTS.md of a
/// new project: renaming one of them breaks the generator of the fiber command, so
/// it fails here first.
void main() {
  final repository = Repository.locate();

  test('the shape of a service keeps the sections and markers fiber create reads', () {
    // Arrange
    final page = repository.read('docs/services/shape.mdx');

    // Act
    final lines = page.split('\n');

    // Assert
    expect(lines, containsAllInOrder(_shapeHeadings));
    expect(page, contains('{/* agents:service:start */}\n```dart\n// file: lib/src/'));
    expect(page, contains('{/* agents:service:end */}'));
    expect(page, contains('{/* agents:when:start */}\n| You need | Write | Not |'));
    expect(page, contains('{/* agents:when:end */}'));
    expect(page, contains('| # | Block | Write | Rule |'));
  });

  test('the rules of the services keep the table fiber create reads', () {
    // Arrange
    final page = repository.read('docs/tooling/services-lints.mdx');

    // Act
    final lines = page.split('\n');

    // Assert
    expect(lines, containsAllInOrder(<String>['## Rules', '| Rule | Reports | Quick fix |']));
  });
}

const List<String> _shapeHeadings = <String>[
  '## The files of a feature',
  '## The complete service',
  '## Block by block',
  '## The implementation',
  '## The extension',
  '## Jobs',
  '## When to use what',
  '## Checking a service',
];
