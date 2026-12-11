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

/// The build hook of `opaldb`, which hands the native library of its engine
/// to the Dart build.
///
/// The library is the cdylib `opaldb` of the crate `opaldb-ffi`, the one C
/// interface of the cargo workspace in `native/` of this package. A package
/// that depends on opaldb needs neither Rust nor a C compiler: the package
/// holds the library already compiled for every desktop target, for iOS,
/// its simulator and Android, in `native/prebuilt/<target>/`, and the hook
/// hands over the one of the target of the build once its bytes match the
/// SHA-256 of its manifest. A library that does not match is refused, never
/// loaded.
///
/// The hook builds the library from its Rust sources with cargo only in
/// three cases: when the root package of the build asks for it, as opaldb itself
/// does for its contributors, with
///
/// ```yaml
/// hooks:
///   user_defines:
///     opaldb:
///       source_build: true
/// ```
///
/// in its `pubspec.yaml`, when the package holds no prebuilt library for
/// the target, or when the app supports an older iOS or Android than the
/// prebuilt library does (iOS 15, Android API 24, the oldest a Flutter app
/// supports). Cargo then compiles in release into the shared output
/// directory of the hook, where it keeps its work from one build to the
/// next, and the hook names every source of the workspace, so that Dart runs
/// it again only when one of them changes. When cargo is missing or fails,
/// the build stops with a message that says what to install.
///
/// Dart runs this hook before `dart run`, `dart test` and `dart build`, so a
/// package that depends on opaldb gets the library of its own target without
/// a step of its own.
library;

import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';

import 'src/cargo.dart';
import 'src/engine.dart';

/// The user-define that asks for a build of the engine from its sources.
const String _sourceBuild = 'source_build';

/// Adds the library of the target of the build as the code asset
/// `package:opaldb/native`, which every binding of the library names.
void main(List<String> arguments) async {
  await build(arguments, (input, output) async {
    if (!input.config.buildCodeAssets) return;
    final code = input.config.code;
    final target = EngineTarget.of(code);
    final isSourceBuild = input.userDefines[_sourceBuild] == true;
    final refusal = prebuiltRefusal(code);
    final prebuilt = isSourceBuild || refusal != null
        ? null
        : verifiedPrebuilt(packageRoot: input.packageRoot, target: target);
    final workspace = input.packageRoot.resolve('native/');
    final library =
        prebuilt ??
        await buildFromSource(
          workspace: workspace,
          targetDirectory: input.outputDirectoryShared.resolve('cargo/'),
          target: target,
          variables: _variables(code: code, target: target),
          reason: isSourceBuild
              ? 'opaldb builds its engine from its Rust sources because '
                    'hooks.user_defines.opaldb.$_sourceBuild is true'
              : refusal != null
              ? 'opaldb builds its engine from its Rust sources because '
                    '$refusal'
              : 'opaldb has no prebuilt engine for $target, so it must build '
                    'it from its Rust sources',
        );
    output.assets.code.add(
      CodeAsset(
        package: input.packageName,
        name: 'native',
        linkMode: DynamicLoadingBundled(),
        file: library.uri,
      ),
    );
    output.dependencies.addAll(
      prebuilt == null
          ? [for (final source in engineSources(workspace)) source.uri]
          : [
              target
                  .prebuiltDirectory(input.packageRoot)
                  .resolve(PrebuiltManifest.fileName),
              prebuilt.uri,
            ],
    );
  });
}

/// The variables of the environment cargo builds [target] with for the
/// build [code] is configured for: the oldest iOS or Android API level the
/// app supports, and the NDK the Dart build names, or else the one of the
/// machine.
Map<String, String> _variables({
  required CodeConfig code,
  required EngineTarget target,
}) {
  final isAndroid = target.os == OS.android;
  final compiler = isAndroid ? code.cCompiler?.compiler : null;
  return targetVariables(
    target: target,
    iOSVersion: target.os == OS.iOS
        ? code.iOS.deploymentVersion.major
        : prebuiltIOSVersion,
    androidApi: isAndroid ? code.android.targetNdkApi : prebuiltAndroidApi,
    androidToolchain: !isAndroid
        ? null
        : compiler != null
        ? File.fromUri(compiler).parent.path
        : findAndroidToolchain(Platform.environment),
  );
}
