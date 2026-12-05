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

/// A throwaway git repository written in the system temporary folder, with
/// the given files, deleted at the end of the test.
///
/// ```dart
/// final fixture = FixtureRepository.create(<String, String>{
///   'packages/a/pubspec.yaml': 'name: a\n',
/// });
/// fixture.repository.files(); // [packages/a/pubspec.yaml]
/// ```
final class FixtureRepository {
  /// The repository to give to the code under test.
  final Repository repository;

  FixtureRepository._(this.repository);

  /// A repository holding [files], mapped from their relative path to their
  /// text, not committed yet.
  factory FixtureRepository.create(Map<String, String> files) {
    final directory = Directory.systemTemp.createTempSync('caleb_ci_');
    addTearDown(() => directory.deleteSync(recursive: true));
    final fixture =
        FixtureRepository._(Repository(directory.resolveSymbolicLinksSync()))
          .._git(<String>['init', '-q', '-b', 'main'])
          .._git(<String>['config', 'user.email', 'ci@example.com'])
          .._git(<String>['config', 'user.name', 'CI'])
          .._git(<String>['config', 'commit.gpgsign', 'false'])
          ..write(files);
    return fixture;
  }

  /// Writes [files], mapped from their relative path to their text.
  void write(Map<String, String> files) {
    for (final entry in files.entries) {
      File(p.join(repository.root, entry.key))
        ..createSync(recursive: true)
        ..writeAsStringSync(entry.value);
    }
  }

  /// Commits every file with the message [message] and returns the commit.
  String commit(String message) {
    _git(<String>['add', '-A']);
    _git(<String>['commit', '-q', '--allow-empty', '-m', message]);
    return _git(<String>['rev-parse', 'HEAD']).trim();
  }

  /// Creates the lightweight tag [name] on the last commit.
  void tag(String name) => _git(<String>['tag', name]);

  String _git(List<String> arguments) {
    final result = Process.runSync(
      'git',
      arguments,
      workingDirectory: repository.root,
    );
    if (result.exitCode != 0) {
      throw ProcessException('git', arguments, '${result.stderr}');
    }
    return result.stdout as String;
  }
}

/// The text of a `pubspec.yaml` named [name], with the path dependencies
/// [paths] and the given extra YAML.
String pubspec({
  required String name,
  Map<String, String> paths = const <String, String>{},
  String version = '1.0.0',
  String extra = '',
}) {
  final buffer = StringBuffer()
    ..writeln('name: $name')
    ..writeln('version: $version')
    ..writeln('environment:')
    ..writeln('  sdk: ">=3.13.0 <4.0.0"')
    ..writeln('dependencies:')
    ..writeln('  meta: ^1.16.0');
  for (final entry in paths.entries) {
    buffer
      ..writeln('  ${entry.key}:')
      ..writeln('    path: ${entry.value}');
  }
  buffer.write(extra);
  return buffer.toString();
}
