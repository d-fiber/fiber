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

/// The build hook of `opaldb`, which compiles its native library with
/// cargo and hands it to the Dart build.
///
/// The library is the cdylib `opaldb` of the crate `opaldb-ffi`, the one
/// C interface of the cargo workspace in `native/` of this package, whose
/// other crates it holds: `opaldb-media`, which keeps the files of a tree
/// in lossless forms lighter than the files themselves
/// (`package:opaldb/src/media/asset_form.dart`), and `opaldb-core`, whose
/// frozen compressor writes the body of every page of a document
/// (`package:opaldb/src/nodes/pages/node_page.dart`). It is built from its
/// sources, the C of libwebp and zstd included, which cargo compiles
/// itself, so that no library has to be installed on the machine; the
/// machine needs Rust and a C compiler, as the engine of this repository
/// does.
///
/// Dart runs this hook before `dart run`, `dart test` and `dart build`, so
/// a package that depends on `opaldb` gets the library of its own target
/// without a step of its own. The library is compiled in release into the
/// shared output directory of the hook, where cargo keeps its work from one
/// build to the next, and the hook names every source of the workspace, so
/// Dart runs it again only when one of them changes.
///
/// Cargo is found as `$CARGO`, then in `$CARGO_HOME/bin`, then in
/// `~/.cargo/bin`, where rustup installs it, then on the path, since a hook
/// does not run in a login shell. It runs from `native/`, so that the
/// `rust-toolchain.toml` there picks the compiler.
library;

import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';

/// Compiles the library for the target of the build and adds it as the
/// code asset `package:opaldb/native`, which every binding of the library
/// names.
void main(List<String> arguments) async {
  await build(arguments, (input, output) async {
    if (!input.config.buildCodeAssets) return;
    final code = input.config.code;
    final triple = _rustTarget(code.targetOS, code.targetArchitecture);
    final workspace = input.packageRoot.resolve('native/');
    final target = input.outputDirectoryShared.resolve('cargo/');
    final cargo = await Process.run(_cargo(), [
      'build',
      '--release',
      '--locked',
      '--manifest-path',
      workspace.resolve('Cargo.toml').toFilePath(),
      '--package',
      'opaldb-ffi',
      '--target-dir',
      target.toFilePath(),
      '--target',
      triple,
    ], workingDirectory: workspace.toFilePath());
    if (cargo.exitCode != 0) {
      throw _HookError(
        'cargo could not build the native library of opaldb; it needs Rust '
        'and a C compiler:\n${cargo.stderr}',
      );
    }
    output.assets.code.add(
      CodeAsset(
        package: input.packageName,
        name: 'native',
        linkMode: DynamicLoadingBundled(),
        file: target.resolve(
          '$triple/release/${code.targetOS.dylibFileName('opaldb')}',
        ),
      ),
    );
    output.dependencies.addAll(_sources(workspace));
  });
}

/// The failure of the build hook, whose message the Dart build prints.
final class _HookError implements Exception {
  /// A failure saying [message].
  const _HookError(this.message);

  /// What went wrong, with what cargo wrote on its standard error.
  final String message;

  @override
  String toString() => message;
}

/// The Rust target triple of [os] on [architecture].
///
/// Throws a [_HookError] for a target the library is not built for, which
/// stops the build rather than handing over a library of another target.
String _rustTarget(OS os, Architecture architecture) {
  final cpu = switch (architecture) {
    Architecture.arm64 => 'aarch64',
    Architecture.x64 => 'x86_64',
    _ => throw _HookError('opaldb is not built for $architecture'),
  };
  return switch (os) {
    OS.macOS => '$cpu-apple-darwin',
    OS.linux => '$cpu-unknown-linux-gnu',
    OS.windows => '$cpu-pc-windows-msvc',
    _ => throw _HookError('opaldb is not built for $os'),
  };
}

/// The command of cargo, as the hook finds it.
String _cargo() {
  final environment = Platform.environment;
  if (environment['CARGO'] case final cargo? when cargo.isNotEmpty) {
    return cargo;
  }
  final name = Platform.isWindows ? 'cargo.exe' : 'cargo';
  final homes = [
    if (environment['CARGO_HOME'] case final home? when home.isNotEmpty) home,
    if (environment['HOME'] ?? environment['USERPROFILE'] case final home?)
      '$home/.cargo',
  ];
  for (final home in homes) {
    final candidate = File('$home/bin/$name');
    if (candidate.existsSync()) return candidate.path;
  }
  return name;
}

/// Every file of the workspace at [workspace] whose change changes the
/// library: its manifest, its lock file, its toolchain, and the manifest
/// and sources of each of its crates; the tests of a crate are left out.
List<Uri> _sources(Uri workspace) => [
  workspace.resolve('Cargo.toml'),
  workspace.resolve('Cargo.lock'),
  workspace.resolve('rust-toolchain.toml'),
  for (final crate in Directory.fromUri(workspace).listSync())
    if (crate is Directory &&
        File('${crate.path}/Cargo.toml').existsSync()) ...[
      File('${crate.path}/Cargo.toml').uri,
      for (final entity in Directory(
        '${crate.path}/src',
      ).listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.rs')) entity.uri,
    ],
];
