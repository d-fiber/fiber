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

import 'dart:convert';

import 'package:caleb_ci/src/affected/affected_packages.dart';
import 'package:caleb_ci/src/affected/affected_report.dart';
import 'package:caleb_ci/src/release/release_plan.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

void main() {
  final repository = Repository.locate();
  final workspace = Workspace.load(repository: repository);

  Map<String, Object?> entryOf(AffectedPackages affected) {
    final report = AffectedReport.of(affected: affected, files: repository.files().toSet());
    final matrix = jsonDecode(report.matrixJson) as Map<String, Object?>;
    final include = (matrix['include']! as List<Object?>).cast<Map<String, Object?>>();
    return include.singleWhere((entry) => entry['name'] == 'fiber_cli');
  }

  test('fiber_cli is a package of the repository, which runs fiber forge from its sdk', () {
    // Act
    final package = workspace.named('fiber_cli');

    // Assert
    expect(package?.path, 'fiber/cli');
    expect(package?.pathDependencies, <String>{'fiber/forge/sdk', 'fiber/forge/sdk/server'});
  });

  test('a change in fiber_cli tests fiber_cli as a Dart package', () {
    // Arrange
    final detector = AffectedDetector(workspace);

    // Act
    final affected = detector.detect(<String>['fiber/cli/lib/src/tool/commands/common/doctor/doctor.dart']);
    final entry = entryOf(affected);

    // Assert
    expect(affected.packages.map((item) => item.package.name), <String>['fiber_cli']);
    expect(entry['kind'], 'dart');
    expect(entry['test_runner'], 'dart');
    expect(entry['codegen'], 'none');
    expect(entry['analyze_paths'], '.');
  });

  test('fiber_cli is released with the umbrella packages', () {
    // Act
    const released = ReleasePlanner.releasedPackages;

    // Assert
    expect(released, <String>['fiber_app', 'fiber_services', 'fiber_cli']);
  });
}
