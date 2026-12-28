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

import 'package:caleb_ci/src/analysis/plugin_options.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  test('a plugins block of its own turns a plugin on', () {
    // Arrange
    final fixture = FixtureRepository.create(<String, String>{
      'app/analysis_options.yaml': 'include: lib/core_lints.yaml\n\nplugins:\n  fiber_lint: ^2.0.2\n',
    });

    // Act
    final isOn = isPluginTurnedOn(repository: fixture.repository, directory: 'app');

    // Assert
    expect(isOn, isTrue);
  });

  test('the include of a lints.yaml of Fiber turns its plugin on', () {
    // Arrange
    final fixture = FixtureRepository.create(<String, String>{
      'example/analysis_options.yaml': 'include: package:fiber_app/lints.yaml\n',
    });

    // Act
    final isOn = isPluginTurnedOn(repository: fixture.repository, directory: 'example');

    // Assert
    expect(isOn, isTrue);
  });

  test('options without a plugin, or no options at all, turn nothing on', () {
    // Arrange
    final fixture = FixtureRepository.create(<String, String>{
      'corpus/analysis_options.yaml': 'formatter:\n  page_width: 120\n',
      'bare/pubspec.yaml': 'name: bare\n',
    });

    // Act
    final isCorpusOn = isPluginTurnedOn(repository: fixture.repository, directory: 'corpus');
    final isBareOn = isPluginTurnedOn(repository: fixture.repository, directory: 'bare');

    // Assert
    expect(isCorpusOn, isFalse);
    expect(isBareOn, isFalse);
  });
}
