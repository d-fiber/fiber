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

/// The check of the prebuilt libraries of the engine of `opaldb` against
/// the sources of the engine.
library;

import 'dart:io';

import '../../hook/src/engine.dart';

/// The prebuilt library of one target, as the check finds it.
final class PrebuiltState {
  /// The state of the library of [target], described by [manifest], whose
  /// bytes match it when [isIntact] and whose sources are the current ones
  /// when [isFresh].
  const PrebuiltState({
    required this.target,
    required this.manifest,
    required this.isIntact,
    required this.isFresh,
  });

  /// The target of the library.
  final EngineTarget target;

  /// The manifest of the library.
  final PrebuiltManifest manifest;

  /// Whether the library is there with the size and the SHA-256 of its
  /// manifest.
  final bool isIntact;

  /// Whether the library was built from the current sources of the engine.
  final bool isFresh;
}

/// The prebuilt libraries of the package at [packageRoot], one for each
/// folder of `native/prebuilt/` that holds a manifest, sorted by target.
List<PrebuiltState> prebuiltStates({required Uri packageRoot}) {
  final current = sourcesDigest(packageRoot.resolve('native/'));
  final prebuilt = Directory.fromUri(packageRoot.resolve('native/prebuilt/'));
  if (!prebuilt.existsSync()) return [];
  final names = [
    for (final entity in prebuilt.listSync())
      if (entity is Directory)
        entity.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty),
  ]..sort();
  return [
    for (final name in names)
      if (_state(
            packageRoot: packageRoot,
            target: EngineTarget.parse(name),
            sources: current,
          )
          case final state?)
        state,
  ];
}

/// The desktop targets the package at [packageRoot] holds no prebuilt
/// library for.
List<EngineTarget> missingTargets({required Uri packageRoot}) => [
  for (final target in EngineTarget.desktop)
    if (PrebuiltManifest.read(target.prebuiltDirectory(packageRoot)) == null)
      target,
];

/// The state of the library of [target] in the package at [packageRoot]
/// against the digest [sources] of the current sources, or `null` when the
/// package holds no manifest for [target].
PrebuiltState? _state({
  required Uri packageRoot,
  required EngineTarget target,
  required String sources,
}) {
  final directory = target.prebuiltDirectory(packageRoot);
  final manifest = PrebuiltManifest.read(directory);
  if (manifest == null) return null;
  final library = File.fromUri(directory.resolve(manifest.file));
  final isIntact =
      library.existsSync() &&
      library.lengthSync() == manifest.bytes &&
      fileDigest(library) == manifest.sha256;
  return PrebuiltState(
    target: target,
    manifest: manifest,
    isIntact: isIntact,
    isFresh: manifest.sources == sources,
  );
}
