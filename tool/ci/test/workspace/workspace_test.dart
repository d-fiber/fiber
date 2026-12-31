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

import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';
import '../support/sample_workspace.dart';

void main() {
  test('the examples belong to their package and tool/ci is left out', () {
    // Arrange
    final workspace = sampleWorkspace();

    // Act
    final names = workspace.packages.map((package) => package.name);

    // Assert
    expect(names, <String>['core', 'lonely', 'sensor', 'shell', 'widgets']);
    expect(workspace.named('widgets')!.example!.name, 'widgets_example');
  });

  test('a package nested in another is a package of its own, with its example', () {
    // Arrange
    final repository = FixtureRepository.create(<String, String>{
      'targets/app/pubspec.yaml': pubspec(name: 'app'),
      'targets/app/devtools/pubspec.yaml': pubspec(name: 'app_devtools', paths: <String, String>{'app': '..'}),
      'targets/app/devtools/example/pubspec.yaml': pubspec(
        name: 'app_devtools_example',
        paths: <String, String>{'app': '../..'},
      ),
    }).repository;
    final workspace = Workspace.load(repository: repository);

    // Act
    final devtools = workspace.named('app_devtools');

    // Assert
    expect(workspace.packages.map((package) => package.name), <String>['app', 'app_devtools']);
    expect(devtools!.example!.name, 'app_devtools_example');
    expect(devtools.pathDependencies, <String>{'targets/app'});
  });

  test('the root of a pub workspace is not a package and lists its members', () {
    // Arrange
    final repository = FixtureRepository.create(<String, String>{
      'fiber/forge/pubspec.yaml': 'name: forge_workspace\nworkspace:\n  - sdk\n  - sdk/server\n',
      'fiber/forge/sdk/pubspec.yaml': pubspec(name: 'sdk'),
      'fiber/forge/sdk/server/pubspec.yaml': pubspec(name: 'server', paths: <String, String>{'sdk': '..'}),
      'fiber/cli/pubspec.yaml': pubspec(name: 'cli', paths: <String, String>{'server': '../forge/sdk/server'}),
    }).repository;
    final workspace = Workspace.load(repository: repository);

    // Act
    final names = workspace.packages.map((package) => package.name);

    // Assert
    expect(names, <String>['cli', 'sdk', 'server']);
    expect(workspace.workspaceRoots.single.workspaceMembers, <String>['fiber/forge/sdk', 'fiber/forge/sdk/server']);
  });
}
