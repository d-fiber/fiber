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

/// Builds the prebuilt libraries of the engine of `opaldb` and checks them
/// against the sources of the engine, for the contributors of opaldb.
///
/// ```sh
/// dart run tool/prebuilt.dart build                # the target of this machine
/// dart run tool/prebuilt.dart build linux-x64 linux-arm64
/// dart run tool/prebuilt.dart build android-arm64 android-arm android-x64
/// dart run tool/prebuilt.dart check
/// ```
///
/// `build` compiles the library of each target named, or of the machine
/// when none is, copies it to `native/prebuilt/<target>/` and writes its
/// manifest. A target of the operating system of the machine is built by
/// cargo; Linux is always built with `cargo zigbuild` against glibc 2.28, so
/// that the library loads on every distribution since 2018, and Windows from
/// another system with `cargo zigbuild` too, which needs `zig` and
/// `cargo-zigbuild` on the path. macOS and iOS are built on a Mac only, with
/// Xcode. Android is built on any system with the Android NDK (see
/// [findAndroidToolchain]), for [prebuiltAndroidApi].
///
/// `check` fails when a prebuilt library does not match its manifest, was
/// built from other sources than the current ones, so that a change of the
/// engine without new libraries is caught, or breaks what its system asks of
/// it (see [libraryFlaws]); it lists the targets that have no library.
library;

import 'dart:io';

import 'package:code_assets/code_assets.dart';

import '../hook/src/cargo.dart';
import '../hook/src/engine.dart';
import 'src/prebuilt_check.dart';

/// The oldest glibc a Linux library is linked against.
const String _glibc = '2.28';

/// Runs the command of [arguments]: `build` or `check`.
Future<void> main(List<String> arguments) async {
  final packageRoot = File.fromUri(Platform.script).parent.parent.uri;
  try {
    switch (arguments) {
      case ['check']:
        exitCode = _check(packageRoot) ? 0 : 1;
      case ['build', ...final names]:
        final targets = names.isEmpty
            ? [
                EngineTarget(
                  os: OS.current,
                  architecture: Architecture.current,
                ),
              ]
            : [for (final name in names) EngineTarget.parse(name)];
        for (final target in targets) {
          await _build(packageRoot: packageRoot, target: target);
        }
      default:
        stderr.writeln(
          'Usage: dart run tool/prebuilt.dart build [<target>...] | check\n'
          'Targets: ${EngineTarget.all.join(', ')}',
        );
        exitCode = 64;
    }
  } on EngineBuildError catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  } on FormatException catch (error) {
    stderr.writeln('${error.message}: ${error.source}');
    exitCode = 64;
  }
}

/// Prints the state of every prebuilt library of the package at
/// [packageRoot] and the targets without one, and whether every library is
/// intact, fresh and without a flaw.
bool _check(Uri packageRoot) {
  final states = prebuiltStates(packageRoot: packageRoot);
  var isClean = true;
  for (final state in states) {
    final problem = !state.isIntact
        ? 'does not match its manifest'
        : !state.isFresh
        ? 'was built from other sources; rebuild it'
        : state.flaws.isNotEmpty
        ? state.flaws.join('; ')
        : 'ok';
    if (problem != 'ok') isClean = false;
    stdout.writeln(
      '${state.target.name.padRight(20)} ${state.manifest.triple.padRight(26)} '
      '${_megabytes(state.manifest.bytes).padLeft(8)}  $problem',
    );
  }
  final missing = missingTargets(packageRoot: packageRoot);
  if (missing.isNotEmpty) {
    stdout.writeln('No prebuilt library for: ${missing.join(', ')}');
  }
  if (!isClean) {
    stderr.writeln(
      'Some prebuilt libraries do not match the sources of native/ or their '
      'system: run '
      '`dart run tool/prebuilt.dart build <target>` for each of them, or the '
      'workflow prebuilt.',
    );
  }
  return isClean;
}

/// Builds the library of [target] from the sources of the package at
/// [packageRoot] and writes it with its manifest in its prebuilt folder.
Future<void> _build({
  required Uri packageRoot,
  required EngineTarget target,
}) async {
  final workspace = packageRoot.resolve('native/');
  final sources = sourcesDigest(workspace);
  final host = OS.current;
  final isZig = target.os == OS.linux || (target.os == OS.windows && host != OS.windows);
  if ((target.os == OS.macOS || target.os == OS.iOS) && host != OS.macOS) {
    throw EngineBuildError('$target is built on macOS only.');
  }
  final variables = targetVariables(
    target: target,
    androidToolchain: target.os == OS.android ? findAndroidToolchain(Platform.environment) : null,
  );
  final triple = isZig ? _zigTriple(target) : target.rustTriple;
  final cargo = findCargo(Platform.environment);
  if (cargo == null) {
    throw const EngineBuildError(
      'cargo was not found. $sourceBuildRequirements',
    );
  }
  final rustup = File(cargo).parent.uri.resolve(
    Platform.isWindows ? 'rustup.exe' : 'rustup',
  );
  if (File.fromUri(rustup).existsSync()) {
    await _run(
      rustup.toFilePath(),
      arguments: ['target', 'add', triple],
      workingDirectory: workspace,
    );
  }
  final targetDirectory = workspace.resolve('target/prebuilt/');
  final linkTriple = target.os == OS.linux ? '$triple.$_glibc' : triple;
  await _run(
    cargo,
    arguments: [
      if (isZig) 'zigbuild' else 'build',
      '--release',
      '--locked',
      '--package',
      'opaldb-ffi',
      '--target-dir',
      targetDirectory.toFilePath(),
      '--target',
      linkTriple,
    ],
    workingDirectory: workspace,
    environment: variables,
  );
  if (sourcesDigest(workspace) != sources) {
    throw EngineBuildError(
      'The sources of native/ changed during the build of $target; build '
      'it again.',
    );
  }
  final built = File.fromUri(
    targetDirectory.resolve('$triple/release/${target.libraryFileName}'),
  );
  final directory = Directory.fromUri(target.prebuiltDirectory(packageRoot));
  if (directory.existsSync()) directory.deleteSync(recursive: true);
  directory.createSync(recursive: true);
  final library = built.copySync(
    directory.uri.resolve(target.libraryFileName).toFilePath(),
  );
  final flaws = libraryFlaws(target: target, library: library);
  if (flaws.isNotEmpty) {
    directory.deleteSync(recursive: true);
    throw EngineBuildError(
      'The library of $target breaks what its system asks of it: '
      '${flaws.join('; ')}.',
    );
  }
  final manifest = PrebuiltManifest(
    file: target.libraryFileName,
    sha256: fileDigest(library),
    bytes: library.lengthSync(),
    triple: triple,
    sources: sources,
  )..write(directory.uri);
  stdout.writeln(
    '${target.name}: ${library.path} (${_megabytes(manifest.bytes)}, '
    '$triple)',
  );
}

/// The Rust triple `cargo zigbuild` builds [target] with: the GNU triple of
/// Windows, which zig links without the Visual Studio tools.
String _zigTriple(EngineTarget target) => switch (target.os) {
  OS.windows => switch (target.architecture) {
    Architecture.x64 => 'x86_64-pc-windows-gnu',
    Architecture.arm64 => 'aarch64-pc-windows-gnullvm',
    _ => throw EngineBuildError('opaldb has no engine for $target.'),
  },
  _ => target.rustTriple,
};

/// Runs [executable] with [arguments] in [workingDirectory], with
/// [environment] added to the environment of this process, its output
/// shown as it comes, and throws an [EngineBuildError] when it fails.
Future<void> _run(
  String executable, {
  required List<String> arguments,
  required Uri workingDirectory,
  Map<String, String> environment = const {},
}) async {
  final Process process;
  try {
    process = await Process.start(
      executable,
      arguments,
      workingDirectory: workingDirectory.toFilePath(),
      environment: environment,
      mode: ProcessStartMode.inheritStdio,
    );
  } on ProcessException catch (error) {
    throw EngineBuildError(
      '$executable could not be started: ${error.message}. '
      '$sourceBuildRequirements',
    );
  }
  final code = await process.exitCode;
  if (code != 0) {
    throw EngineBuildError(
      '`$executable ${arguments.join(' ')}` failed with the code $code.',
    );
  }
}

/// [bytes] in megabytes, with one decimal.
String _megabytes(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
