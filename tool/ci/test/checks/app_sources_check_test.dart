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

import 'package:caleb_ci/src/checks/app_sources_check.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    const check = AppSourcesCheck();
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  const src = 'targets/app/lib/src';

  final layout = <String, String>{
    '$src/run_app.dart': "import 'package:fiber_app/src/app/fiber_app.dart';\n",
    '$src/app/fiber_app.dart': 'final class AppRoot {}\n',
    '$src/values/format/cldr/by_style.dart': 'final class ByStyle {}\n',
    '$src/navigation/router/intents/navigation_intents/go_intent.dart': 'final class GoIntent {}\n',
    '$src/state/a/b/c/d/e/f/g/h/i/ten_levels.dart': 'final class TenLevels {}\n',
    '$src/theme/tokens/spacing.dart': 'final class Spacing {}\n',
    '$src/platform/platform_scope.dart': 'final class PlatformScope {}\n',
    '$src/libraries/common_api.dart': 'final class CommonApi {}\n',
    '$src/tooling/format/writing/locales_file.dart':
        "import 'package:fiber_app/src/values/format/cldr/by_style.dart';\n",
    'targets/app/lints/lib/src/assets/tree/reading/deep/folder.dart': 'final class Folder {}\n',
  };

  test('the families, run_app.dart and ten levels pass', () {
    // Act
    final findings = run(layout);

    // Assert
    expect(findings, isEmpty);
  });

  test('a folder or a file outside the families fails', () {
    // Arrange
    final files = <String, String>{
      ...layout,
      '$src/provider/provider.dart': 'final class Provider {}\n',
      '$src/helpers.dart': 'void help() {}\n',
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith('$src/helpers.dart: a file directly in $src:'),
      startsWith('$src/provider/provider.dart: provider is not a family of $src:'),
    ]);
  });

  test('an eleventh folder below lib/src fails', () {
    // Arrange
    final files = <String, String>{
      ...layout,
      '$src/values/a/b/c/d/e/f/g/h/i/j/date_helper.dart': 'final class DateHelper {}\n',
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[startsWith('$src/values/a/b/c/d/e/f/g/h/i/j/date_helper.dart: 11 folders')]);
  });

  test('a runtime file that imports tooling fails, in any form', () {
    // Arrange
    const writer = 'package:fiber_app/src/tooling/format/writing/locales_file.dart';
    final files = <String, String>{
      ...layout,
      '$src/values/format/format.dart':
          "import '$writer';\n"
          "import '../../tooling/format/writing/locales_file.dart';\n"
          "export 'cldr/by_style.dart'\n"
          "    if (dart.library.io) 'package:fiber_app/src/tooling/x.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith('$src/values/format/format.dart:1: imports $writer,'),
      startsWith(
        '$src/values/format/format.dart:2: imports '
        '../../tooling/format/writing/locales_file.dart,',
      ),
      startsWith(
        '$src/values/format/format.dart:3: imports '
        'package:fiber_app/src/tooling/x.dart,',
      ),
    ]);
  });
}
