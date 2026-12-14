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

  test('a path dependency of the example is a dependency of the package', () {
    // Arrange
    final workspace = sampleWorkspace();

    // Act
    final dependencies = workspace.dependenciesOf(workspace.named('shell')!);

    // Assert
    expect(dependencies.map((package) => package.name), <String>['widgets']);
  });

  test('the dependents of a package are found through other packages', () {
    // Arrange
    final workspace = sampleWorkspace();
    final core = workspace.named('core')!;

    // Act
    final dependents = workspace.dependentsOf(<Package>{core});

    // Assert
    expect(dependents.keys.map((package) => package.name).toSet(), <String>{'widgets', 'shell'});
    expect(dependents.values.toSet(), <Package>{core});
  });

  test('the owner of a file is the package whose folder holds it', () {
    // Arrange
    final workspace = sampleWorkspace();

    // Act
    final owner = workspace.ownerOf('packages/widgets/example/lib/main.dart');
    final none = workspace.ownerOf('README.md');

    // Assert
    expect(owner!.name, 'widgets');
    expect(none, isNull);
  });

  test('a package nested in another owns its files and depends on it', () {
    // Arrange
    final repository = FixtureRepository.create(<String, String>{
      'fiber/app/pubspec.yaml': pubspec(name: 'app'),
      'fiber/app/devtools/pubspec.yaml': pubspec(name: 'app_devtools', paths: <String, String>{'app': '..'}),
      'fiber/app/devtools/example/pubspec.yaml': pubspec(
        name: 'app_devtools_example',
        paths: <String, String>{'app': '../..'},
      ),
    }).repository;
    final workspace = Workspace.load(repository: repository);
    final app = workspace.named('app')!;

    // Act
    final owner = workspace.ownerOf('fiber/app/devtools/lib/main.dart');
    final dependents = workspace.dependentsOf(<Package>{app});

    // Assert
    expect(owner!.name, 'app_devtools');
    expect(owner.example!.name, 'app_devtools_example');
    expect(dependents.keys.map((package) => package.name), <String>['app_devtools']);
  });

  test('the root of a pub workspace is not a package and its files belong to its members', () {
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
    final members = workspace.workspaceMembersOf('fiber/forge/pubspec.lock');
    final none = workspace.workspaceMembersOf('fiber/forge/sdk/README.md');

    // Assert
    expect(names, <String>['cli', 'sdk', 'server']);
    expect(workspace.workspaceRoots.single.workspaceMembers, <String>['fiber/forge/sdk', 'fiber/forge/sdk/server']);
    expect(members.map((package) => package.name), <String>['sdk', 'server']);
    expect(none, isEmpty);
  });
}
