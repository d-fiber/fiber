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

import 'package:analyzer/file_system/file_system.dart';
import 'package:yaml/yaml.dart';

/// The file that names a package.
const String _pubspec = 'pubspec.yaml';

/// The folder of the code a package ships.
const String _lib = 'lib';

/// The folder of the example package of a package.
const String _example = 'example';

/// The name a `pubspec.yaml` gives its package.
final RegExp _packageName = RegExp(r'^name:\s*(\S+)', multiLine: true);

/// The packages [file] belongs to, nearest first: the one the nearest
/// `pubspec.yaml` above it names, then, when that `pubspec.yaml` is in an
/// `example` folder, the package the example shows. Empty when no
/// `pubspec.yaml` is found.
///
/// ```dart
/// enclosingPackageNames(file); // <String>['observable_example', 'fiber_observable']
/// ```
List<String> enclosingPackageNames(File file) {
  final names = <String>[];
  for (var folder = file.parent; ; folder = folder.parent) {
    final pubspec = folder.getFile(_pubspec);
    if (pubspec.exists) {
      final name = _packageName.firstMatch(pubspec.readAsStringSync())?[1];
      if (name != null) names.add(name);
      if (names.length > 1 || folder.shortName != _example) return names;
    }
    if (folder.isRoot) return names;
  }
}

/// The packages [file] may import, as the nearest `pubspec.yaml` above it
/// declares them, in their order: its `dependencies`, and its
/// `dev_dependencies` too unless [file] is in the `lib` folder of the
/// package, whose code ships without them. Empty when no `pubspec.yaml` is
/// found or it cannot be read.
///
/// ```dart
/// dependenciesSeenBy(libFile); // <String>['fiber_app']
/// dependenciesSeenBy(testFile); // <String>['fiber_app', 'test']
/// ```
List<String> dependenciesSeenBy(File file) {
  for (var folder = file.parent; ; folder = folder.parent) {
    final pubspec = folder.getFile(_pubspec);
    if (pubspec.exists) {
      final Object? yaml;
      try {
        yaml = loadYaml(pubspec.readAsStringSync());
      } on Exception {
        return const <String>[];
      }
      if (yaml is! Map) return const <String>[];
      final isInLib = _isInLib(file: file, root: folder);
      return <String>[
        for (final section in <Object?>[yaml['dependencies'], if (!isInLib) yaml['dev_dependencies']])
          if (section is Map)
            for (final name in section.keys)
              if (name is String) name,
      ];
    }
    if (folder.isRoot) return const <String>[];
  }
}

/// Whether [file] is in the `lib` folder of the package in [root].
bool _isInLib({required File file, required Folder root}) {
  final context = file.provider.pathContext;
  final parts = context.split(context.relative(file.path, from: root.path));
  return parts.length > 1 && parts.first == _lib;
}
