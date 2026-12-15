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

import 'package:caleb_ci/src/analysis/analysis_step.dart';
import 'package:caleb_ci/src/analysis/package_kind.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

void main() {
  final repository = Repository.locate();
  final workspace = Workspace.load(repository: repository);

  test('fiber_cli is a package of the repository, which takes fiber forge from its repository by git', () {
    // Act
    final package = workspace.named('fiber_cli');

    // Assert
    expect(package?.path, 'fiber/cli');
    expect(package?.pathDependencies, isEmpty);
  });

  test('fiber_cli is analyzed whole as a Dart package', () {
    // Arrange
    final package = workspace.named('fiber_cli')!;

    // Act
    final steps = AnalysisStep.of(package: package, files: repository.files().toSet());

    // Assert
    expect(steps.single.kind, PackageKind.dart);
    expect(steps.single.analyzeCommand, <String>['dart', 'analyze', '--fatal-infos', '.']);
  });
}
