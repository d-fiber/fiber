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
  return options != null && _hasPlugins(file: options, package: package, read: <String>[]);
}

/// The name of the file of the analysis options.
const String _optionsFile = 'analysis_options.yaml';

File? _optionsOf(Directory package) {
  for (var folder = package.absolute; ; folder = folder.parent) {
    final file = File(p.join(folder.path, _optionsFile));
    if (file.existsSync()) return file;
    if (folder.parent.path == folder.path) return null;
  }
}

bool _hasPlugins({required File file, required Directory package, required List<String> read}) {
  final path = p.normalize(file.absolute.path);
  if (read.contains(path) || !file.existsSync()) return false;
  read.add(path);
  final Object? yaml;
  try {
    yaml = loadYaml(file.readAsStringSync());
  } on Exception {
    return false;
  }
  if (yaml is! Map) return false;
  final plugins = yaml['plugins'];
  if (plugins is Map && plugins.isNotEmpty) return true;
  final include = yaml['include'];
  final includes = <Object?>[if (include is List) ...include else include];
  for (final entry in includes) {
    if (entry is! String) continue;
    final included = _resolve(include: entry, from: file, package: package);
    if (included != null && _hasPlugins(file: included, package: package, read: read)) return true;
  }
  return false;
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
