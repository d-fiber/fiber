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

/// Runs every test of `fiber_opaldb_dart` on the native engine of this
/// package.
///
/// ```sh
/// dart run tool/sdk_suite.dart                    # the whole suite
/// dart run tool/sdk_suite.dart -j 4 test/src/tree # arguments go to dart test
/// ```
///
/// The tests of `fiber_opaldb_dart` run in its public CI on an engine
/// written in Dart, which leaves out those tagged `engine`. This tool
/// copies the package `fiber_opaldb_dart` this package resolved, a clone
/// beside it or the package pub.dev gave, into
/// `.dart_tool/sdk_suite/`, adds this package to its dependencies, so that
/// the build hook of `fiber_opaldb` hands the native library to its tests
/// and to the programs they compile with `dart build cli`, and
/// runs `dart test -P native` there with `OPALDB_ENGINE=native`: every test
/// runs, the engine ones included, on the libraries of `native/prebuilt/`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// The entries of `fiber_opaldb_dart` the suite copies.
const List<String> _copied = [
  'lib',
  'test',
  'example',
  'bin',
  'build.yaml',
  'dart_test.yaml',
  'analysis_options.yaml',
  'pubspec.yaml',
];

/// The tests of `fiber_opaldb_dart` the suite leaves out: the one that
/// builds a package depending on `fiber_opaldb_dart` by path, which the
/// copy cannot be, since it depends on this package, which depends on
/// `fiber_opaldb_dart` again; the public CI runs it, and the engine has no
/// part in it.
const List<String> _left = ['test/src/builder/external_package_test.dart'];

/// Copies the package, then runs its tests with [arguments].
Future<void> main(List<String> arguments) async {
  final packageRoot = p.dirname(p.dirname(Platform.script.toFilePath()));
  final sdk = _resolvedRoot(packageRoot: packageRoot, name: 'fiber_opaldb_dart');
  final suite = Directory(p.join(packageRoot, '.dart_tool', 'sdk_suite'));
  if (suite.existsSync()) suite.deleteSync(recursive: true);
  suite.createSync(recursive: true);
  for (final name in _copied) {
    final source = p.join(sdk, name);
    if (FileSystemEntity.isDirectorySync(source)) {
      _copyFolder(from: Directory(source), target: Directory(p.join(suite.path, name)));
    } else if (File(source).existsSync()) {
      File(source).copySync(p.join(suite.path, name));
    }
  }
  for (final name in _left) {
    final left = File(p.join(suite.path, name));
    if (left.existsSync()) left.deleteSync();
  }
  final pubspec = File(p.join(suite.path, 'pubspec.yaml'));
  pubspec.writeAsStringSync(
    pubspec.readAsStringSync().replaceFirst(
      'dependencies:\n',
      'dependencies:\n  fiber_opaldb:\n    path: ${jsonEncode(packageRoot)}\n',
    ),
  );
  stdout.writeln('The tests of $sdk, on the native engine of $packageRoot:');
  final dart = Platform.resolvedExecutable;
  final get = await Process.run(dart, ['pub', 'get', '--offline'], workingDirectory: suite.path);
  if (get.exitCode != 0) {
    final online = await Process.run(dart, ['pub', 'get'], workingDirectory: suite.path);
    if (online.exitCode != 0) {
      stderr.writeln('${online.stdout}${online.stderr}');
      exitCode = online.exitCode;
      return;
    }
  }
  final test = await Process.start(
    dart,
    ['test', '-P', 'native', ...arguments],
    workingDirectory: suite.path,
    environment: {'OPALDB_ENGINE': 'native'},
    mode: ProcessStartMode.inheritStdio,
  );
  exitCode = await test.exitCode;
}

/// The folder of the package [name] as the package at [packageRoot]
/// resolved it.
String _resolvedRoot({required String packageRoot, required String name}) {
  final config = File(p.join(packageRoot, '.dart_tool', 'package_config.json'));
  if (!config.existsSync()) {
    throw StateError('Run `dart pub get` in $packageRoot first.');
  }
  final json = jsonDecode(config.readAsStringSync()) as Map<String, Object?>;
  final packages = (json['packages']! as List<Object?>).cast<Map<String, Object?>>();
  final package = packages.firstWhere((package) => package['name'] == name);
  return p.normalize(config.absolute.uri.resolve(package['rootUri']! as String).toFilePath());
}

/// Copies the files of [from] to [target], keeping their folders.
void _copyFolder({required Directory from, required Directory target}) {
  for (final entity in from.listSync(recursive: true)) {
    if (entity is! File) continue;
    final copy = File(p.join(target.path, p.relative(entity.path, from: from.path)));
    copy.parent.createSync(recursive: true);
    entity.copySync(copy.path);
  }
}
