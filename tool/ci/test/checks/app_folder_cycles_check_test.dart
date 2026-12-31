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

import 'package:caleb_ci/src/checks/app_folder_cycles_check.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> run(Map<String, String> files) {
    final repository = FixtureRepository.create(files).repository;
    const check = AppFolderCyclesCheck();
    return check.run(repository).map((finding) => finding.toString()).toList();
  }

  const src = 'targets/app/lib/src';

  final layers = <String, String>{
    '$src/run_app.dart': "import 'package:fiber_app/src/app/theme/theme.dart';\n",
    '$src/app/theme/theme.dart':
        "import 'package:fiber_app/src/app/theme/fonts/font.dart';\n"
        "import 'colors/color.dart';\n",
    '$src/app/theme/fonts/font.dart': "import 'package:fiber_app/src/app/theme/core/shown.dart';\n",
    '$src/app/theme/colors/color.dart': "import '../core/shown.dart';\n",
    '$src/app/theme/core/shown.dart':
        "import 'package:flutter/widgets.dart';\nimport 'package:fiber_app/fiber_app.dart';\n",
  };

  test('folders that import one way only pass', () {
    // Act
    final findings = run(layers);

    // Assert
    expect(findings, isEmpty);
  });

  test('folders that import one another fail with each step of the cycle', () {
    // Arrange
    final files = <String, String>{
      ...layers,
      '$src/app/theme/core/shown.dart': "import 'package:fiber_app/src/app/theme/theme.dart';\n",
    };

    const message =
        '$src/app/theme/theme.dart:2: the folders app/theme, app/theme/colors, app/theme/core, app/theme/fonts '
        'of $src import one another (app/theme -> app/theme/colors in theme.dart; app/theme -> app/theme/fonts '
        'in theme.dart; app/theme/colors -> app/theme/core in color.dart; app/theme/core -> app/theme in '
        'shown.dart; app/theme/fonts -> app/theme/core in font.dart): move the files they share into a folder '
        'they all import, or merge the folders that cannot stand apart.';

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <String>[message]);
  });

  test('a relative import and a conditional import close a cycle too', () {
    // Arrange
    final files = <String, String>{
      '$src/values/money/amounts/money.dart': "import '../errors/money_error.dart';\n",
      '$src/values/money/errors/money_error.dart':
          "export 'none.dart'\n"
          "    if (dart.library.io) 'package:fiber_app/src/values/money/amounts/money.dart';\n",
      '$src/values/money/errors/none.dart': 'final class None {}\n',
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith('$src/values/money/amounts/money.dart:1: the folders values/money/amounts, values/money/errors '),
    ]);
  });

  test('each cycle gives its own finding, and files outside lib/src are left out', () {
    // Arrange
    final files = <String, String>{
      '$src/state/a/a.dart': "import 'package:fiber_app/src/state/b/b.dart';\n",
      '$src/state/b/b.dart': "import 'package:fiber_app/src/state/a/a.dart';\n",
      '$src/testing/c/c.dart': "import 'package:fiber_app/src/testing/d/d.dart';\n",
      '$src/testing/d/d.dart': "import 'package:fiber_app/src/testing/c/c.dart';\n",
      'targets/app/test/src/state/a/a_test.dart': "import 'package:fiber_app/src/state/b/b.dart';\n",
      'targets/app/lib/fiber_app.dart': "export 'package:fiber_app/src/state/a/a.dart';\n",
    };

    // Act
    final findings = run(files);

    // Assert
    expect(findings, <Matcher>[
      startsWith('$src/state/a/a.dart:1: the folders state/a, state/b of $src'),
      startsWith('$src/testing/c/c.dart:1: the folders testing/c, testing/d of $src'),
    ]);
  });
}
