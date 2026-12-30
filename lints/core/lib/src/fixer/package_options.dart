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

import 'dart:convert';
import 'dart:io';

import 'package:glob/glob.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// Whether the `analysis_options.yaml` that applies to a package turns on an
/// analyzer plugin, under `plugins:`, itself or through the files it
/// includes.
///
/// The file is the one in the package, or else the nearest one above it, as
/// the analyzer finds it. An `include:` is read relative to the file that
/// holds it, and a `package:` one through the `package_config.json` of the
/// package, or of the workspace above it.
///
/// ```dart
/// if (isPluginOn(package)) await PluginProbe(...).run();
/// ```
bool isPluginOn(Directory package) {
  final options = _optionsOf(package);
  if (options == null) return false;
  return _optionsRead(file: options, package: package, read: <String>[]).any((yaml) {
    final plugins = yaml['plugins'];
    return plugins is Map && plugins.isNotEmpty;
  });
}

/// The globs under `analyzer: exclude:` in the `analysis_options.yaml` of
/// the package in [package], itself and the files it includes: the paths,
/// relative to the package, that the analyzer leaves out of it. A glob
/// that ends with `/**` also gives the folder it names, which the analyzer
/// leaves out with its content.
///
/// Empty when the package has no `analysis_options.yaml` of its own: the
/// one above it then belongs to another context root, whose globs are
/// relative to that root.
///
/// ```dart
/// final globs = excludedGlobsOf(package); // <Glob>[Glob('test_fixes/**')]
/// ```
List<Glob> excludedGlobsOf(Directory package) {
  final options = File(p.join(package.path, _optionsFile));
  if (!options.existsSync()) return const <Glob>[];
  return <Glob>[
    for (final yaml in _optionsRead(file: options, package: package, read: <String>[]))
      if (yaml['analyzer'] case {'exclude': final List<Object?> globs})
        for (final glob in globs)
          if (glob is String) ...<Glob>[
            Glob(glob, context: p.posix),
            if (glob.endsWith(_anyBelow)) Glob(glob.substring(0, glob.length - _anyBelow.length), context: p.posix),
          ],
  ];
}

/// Whether [path], a file or a folder of the package in [package], is
/// left out of the analysis by one of [globs], as [excludedGlobsOf] gives
/// them.
bool isExcluded({required String path, required Directory package, required List<Glob> globs}) {
  final relative = p.posix.joinAll(p.split(p.relative(p.absolute(path), from: package.absolute.path)));
  return globs.any((glob) => glob.matches(relative));
}

/// The end of a glob that names everything below a folder.
const String _anyBelow = '/**';

/// The name of the file of the analysis options.
const String _optionsFile = 'analysis_options.yaml';

File? _optionsOf(Directory package) {
  for (var folder = package.absolute; ; folder = folder.parent) {
    final file = File(p.join(folder.path, _optionsFile));
    if (file.existsSync()) return file;
    if (folder.parent.path == folder.path) return null;
  }
}

/// The options in [file] and in the files it includes, in the order read,
/// each file once.
List<Map<Object?, Object?>> _optionsRead({required File file, required Directory package, required List<String> read}) {
  final path = p.normalize(file.absolute.path);
  if (read.contains(path) || !file.existsSync()) return const <Map<Object?, Object?>>[];
  read.add(path);
  final Object? yaml;
  try {
    yaml = loadYaml(file.readAsStringSync());
  } on Exception {
    return const <Map<Object?, Object?>>[];
  }
  if (yaml is! Map) return const <Map<Object?, Object?>>[];
  final include = yaml['include'];
  return <Map<Object?, Object?>>[
    yaml,
    for (final entry in <Object?>[if (include is List) ...include else include])
      if (entry is String)
        if (_resolve(include: entry, from: file, package: package) case final included?)
          ..._optionsRead(file: included, package: package, read: read),
  ];
}

/// The file [include] names, written in [from].
File? _resolve({required String include, required File from, required Directory package}) {
  if (!include.startsWith('package:')) return File(p.normalize(p.join(from.parent.path, include)));
  final parts = include.substring('package:'.length).split('/');
  final root = _packageRoot(name: parts.first, package: package);
  return root == null ? null : File(p.joinAll(<String>[root, 'lib', ...parts.skip(1)]));
}

/// The root of the package [name], as the `package_config.json` of
/// [package] or of a folder above it gives it.
String? _packageRoot({required String name, required Directory package}) {
  for (var folder = package.absolute; ; folder = folder.parent) {
    final config = File(p.join(folder.path, '.dart_tool', 'package_config.json'));
    if (config.existsSync()) return _rootIn(config: config, name: name);
    if (folder.parent.path == folder.path) return null;
  }
}

String? _rootIn({required File config, required String name}) {
  final Object? json;
  try {
    json = jsonDecode(config.readAsStringSync());
  } on FormatException {
    return null;
  }
  if (json case {'packages': final List<Object?> packages}) {
    for (final entry in packages) {
      if (entry case {'name': final String found, 'rootUri': final String rootUri} when found == name) {
        final uri = Uri.parse(rootUri);
        return uri.hasScheme ? p.normalize(uri.toFilePath()) : p.normalize(p.join(config.parent.path, uri.path));
      }
    }
  }
  return null;
}
