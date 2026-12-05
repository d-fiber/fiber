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

import 'package:caleb_ci/src/release/release_notes.dart';
import 'package:caleb_ci/src/release/release_plan.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  FixtureRepository released() {
    final fixture = FixtureRepository.create(<String, String>{
      'fiber_app/pubspec.yaml': pubspec(name: 'fiber_app'),
      'fiber_app/CHANGELOG.md': '## 1.0.0\n\n- First version.\n',
      'fiber_services/pubspec.yaml': pubspec(name: 'fiber_services'),
      'fiber_services/CHANGELOG.md': '## 1.0.0\n\n- First version.\n',
      'cli/pubspec.yaml': pubspec(name: 'fiber_cli'),
      'cli/CHANGELOG.md': '## 1.0.0\n\n- First version.\n',
    });
    fixture.commit('First version');
    return fixture;
  }

  ReleasePlan plan({required FixtureRepository fixture, required String base}) {
    final repository = fixture.repository;
    return ReleasePlanner(
      repository: repository,
      workspace: Workspace.load(repository: repository),
    ).plan(base: base);
  }

  Map<String, String> raised(String version) => <String, String>{
    'fiber_app/pubspec.yaml': pubspec(name: 'fiber_app', version: version),
    'fiber_app/CHANGELOG.md': '## $version\n\n- Fix.\n\n## 1.0.0\n',
    'fiber_services/pubspec.yaml': pubspec(
      name: 'fiber_services',
      version: version,
    ),
    'fiber_services/CHANGELOG.md': '## $version\n\n- Cache.\n\n## 1.0.0\n',
    'cli/pubspec.yaml': pubspec(name: 'fiber_cli', version: version),
    'cli/CHANGELOG.md': '## $version\n\n- Doctor.\n\n## 1.0.0\n',
  };

  test('a raised shared version with its changelog sections is released', () {
    // Arrange
    final fixture = released();
    final base = fixture.commit('Nothing');
    fixture
      ..write(raised('1.0.1'))
      ..commit('Release 1.0.1');

    // Act
    final result = plan(fixture: fixture, base: base);

    // Assert
    expect(result.action, ReleaseAction.release);
    expect(result.tag?.name, 'v1.0.1');
    expect(result.packages.first.previousVersion, '1.0.0');
  });

  test('the notes hold the section of each package', () {
    // Arrange
    final fixture = released();
    final base = fixture.commit('Nothing');
    fixture
      ..write(raised('1.1.0'))
      ..commit('Release 1.1.0');

    // Act
    final notes = plan(fixture: fixture, base: base).notes;

    // Assert
    expect(
      notes,
      isA<CompleteReleaseNotes>().having(
        (complete) => complete.markdown,
        'markdown',
        '## fiber_app\n\n- Fix.\n\n## fiber_services\n\n- Cache.\n\n'
            '## fiber_cli\n\n- Doctor.',
      ),
    );
  });

  test('an unchanged version is not released', () {
    // Arrange
    final fixture = released();
    final base = fixture.commit('Nothing');

    // Act
    final result = plan(fixture: fixture, base: base);

    // Assert
    expect(result.action, ReleaseAction.unchanged);
  });

  test('packages with different versions are refused', () {
    // Arrange
    final fixture = released();
    final base = fixture.commit('Nothing');
    fixture
      ..write(<String, String>{
        'fiber_app/pubspec.yaml': pubspec(name: 'fiber_app', version: '1.0.1'),
        'fiber_app/CHANGELOG.md': '## 1.0.1\n\n- Fix.\n',
      })
      ..commit('Raise fiber_app only');

    // Act
    final result = plan(fixture: fixture, base: base);

    // Assert
    expect(result.action, ReleaseAction.versionMismatch);
    expect(result.tag, isNull);
  });

  test('a raised version without a changelog section is refused', () {
    // Arrange
    final fixture = released();
    final base = fixture.commit('Nothing');
    fixture
      ..write(<String, String>{
        ...raised('1.1.0'),
        'fiber_services/CHANGELOG.md': '## 1.0.0\n',
      })
      ..commit('Raise without notes');

    // Act
    final result = plan(fixture: fixture, base: base);

    // Assert
    expect(result.action, ReleaseAction.missingNotes);
    expect(
      result.notes,
      isA<MissingReleaseNotes>().having(
        (missing) => missing.changelogPaths,
        'changelogPaths',
        <String>['fiber_services/CHANGELOG.md'],
      ),
    );
  });

  test('a version whose tag exists is not released again', () {
    // Arrange
    final fixture = released();
    final base = fixture.commit('Nothing');
    fixture
      ..write(raised('1.0.1'))
      ..commit('Release 1.0.1')
      ..tag('v1.0.1');

    // Act
    final result = plan(fixture: fixture, base: base);

    // Assert
    expect(result.action, ReleaseAction.alreadyTagged);
  });
}
