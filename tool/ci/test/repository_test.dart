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

import 'dart:io';

import 'package:caleb_ci/src/repository.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A folder of the system temporary folder, deleted at the end of the test.
Directory _temporaryFolder() {
  final folder = Directory.systemTemp.createTempSync('caleb_ci_clones_');
  addTearDown(() => folder.deleteSync(recursive: true));
  return Directory(folder.resolveSymbolicLinksSync());
}

/// Makes [path], under [parent], look like a git clone.
void _clone({required Directory parent, required String path}) {
  Directory(p.join(parent.path, path, '.git')).createSync(recursive: true);
}

/// A git working tree at [path] under [parent].
String _workingTree({required Directory parent, required String path}) {
  final root = Directory(p.join(parent.path, path))..createSync(recursive: true);
  final result = Process.runSync('git', <String>['init', '-q', '-b', 'main'], workingDirectory: root.path);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return root.path;
}

void main() {
  test('locate mounts the clones at their short folders', () {
    // Arrange
    final parent = _temporaryFolder();
    final root = _workingTree(parent: parent, path: 'hub');
    _clone(parent: parent, path: 'services');

    // Act
    final repository = Repository.locate(root);

    // Assert
    expect(repository.mounts, <String, String>{'fiber/services': p.join(parent.path, 'services')});
  });

  test('locate mounts no clone of fiber_app, which lives in targets/app', () {
    // Arrange
    final parent = _temporaryFolder();
    final root = _workingTree(parent: parent, path: 'hub');
    _clone(parent: parent, path: 'app');
    _clone(parent: parent, path: 'fiber_app');

    // Act
    final repository = Repository.locate(root);

    // Assert
    expect(repository.mounts, isEmpty);
  });

  test('locate still mounts the clones named like their repository', () {
    // Arrange
    final parent = _temporaryFolder();
    final root = _workingTree(parent: parent, path: 'fiber');
    _clone(parent: parent, path: 'fiber_app_services');

    // Act
    final repository = Repository.locate(root);

    // Assert
    expect(repository.mounts, <String, String>{'fiber/services': p.join(parent.path, 'fiber_app_services')});
  });

  test('locate mounts a git worktree, whose .git is a file', () {
    // Arrange
    final parent = _temporaryFolder();
    final root = _workingTree(parent: parent, path: 'hub');
    File(p.join(parent.path, 'services', '.git'))
      ..createSync(recursive: true)
      ..writeAsStringSync('gitdir: /elsewhere\n');

    // Act
    final repository = Repository.locate(root);

    // Assert
    expect(repository.mounts, <String, String>{'fiber/services': p.join(parent.path, 'services')});
  });

  test('locate prefers the short folder when both clones are there', () {
    // Arrange
    final parent = _temporaryFolder();
    final root = _workingTree(parent: parent, path: 'hub');
    _clone(parent: parent, path: 'services');
    _clone(parent: parent, path: 'fiber_app_services');

    // Act
    final repository = Repository.locate(root);

    // Assert
    expect(repository.mounts, <String, String>{'fiber/services': p.join(parent.path, 'services')});
  });
}
