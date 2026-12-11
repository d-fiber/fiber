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

/// The build of the engine of `opaldb` from its Rust sources by cargo, for
/// the contributors of opaldb and for a target the package holds no
/// prebuilt library for.
library;

import 'dart:io';

import 'engine.dart';

/// What a machine needs to build the engine from its sources.
const String sourceBuildRequirements =
    'Building the engine from its sources needs Rust, installed with rustup '
    '(https://rustup.rs), which picks the version of '
    'native/rust-toolchain.toml by itself, and a C compiler: the Xcode '
    'Command Line Tools on macOS (xcode-select --install), gcc or clang on '
    'Linux, the Visual Studio Build Tools with "Desktop development with C++" '
    'on Windows.';

/// The command of cargo in [environment], or `null` when it has none.
///
/// Cargo is `$CARGO`, then `cargo` in `$CARGO_HOME/bin`, then in
/// `~/.cargo/bin`, where rustup installs it, then on the path, since a build
/// hook does not run in a login shell.
String? findCargo(Map<String, String> environment) {
  final isWindows = Platform.isWindows;
  if (environment['CARGO'] case final cargo? when cargo.isNotEmpty) {
    return cargo;
  }
  final name = isWindows ? 'cargo.exe' : 'cargo';
  final separator = isWindows ? ';' : ':';
  final directories = [
    if (environment['CARGO_HOME'] case final home? when home.isNotEmpty)
      '$home/bin',
    if (environment['HOME'] ?? environment['USERPROFILE'] case final home?
        when home.isNotEmpty)
      '$home/.cargo/bin',
    ...?environment['PATH']?.split(separator),
  ];
  for (final directory in directories) {
    if (directory.isEmpty) continue;
    final candidate = File('$directory/$name');
    if (candidate.existsSync()) return candidate.path;
  }
  return null;
}

/// Builds the library of [target] from the cargo workspace at [workspace]
/// in release, with its work kept in [targetDirectory], and returns it.
///
/// [reason] says why the engine is built from its sources; it begins the
/// message of the [EngineBuildError] thrown when cargo is missing or fails,
/// which says what the machine needs.
Future<File> buildFromSource({
  required Uri workspace,
  required Uri targetDirectory,
  required EngineTarget target,
  required String reason,
  Map<String, String>? environment,
}) async {
  final triple = target.rustTriple;
  final cargo = findCargo(environment ?? Platform.environment);
  if (cargo == null) {
    throw EngineBuildError(
      '$reason, but cargo was not found. $sourceBuildRequirements',
    );
  }
  final ProcessResult result;
  try {
    result = await Process.run(cargo, [
      'build',
      '--release',
      '--locked',
      '--manifest-path',
      workspace.resolve('Cargo.toml').toFilePath(),
      '--package',
      'opaldb-ffi',
      '--target-dir',
      targetDirectory.toFilePath(),
      '--target',
      triple,
    ], workingDirectory: workspace.toFilePath());
  } on ProcessException catch (error) {
    throw EngineBuildError(
      '$reason, but cargo ($cargo) could not be started: ${error.message}. '
      '$sourceBuildRequirements',
    );
  }
  if (result.exitCode != 0) {
    throw EngineBuildError(
      '$reason, but cargo failed. $sourceBuildRequirements\n'
      'cargo wrote:\n${result.stderr}',
    );
  }
  return File.fromUri(
    targetDirectory.resolve('$triple/release/${target.libraryFileName}'),
  );
}
