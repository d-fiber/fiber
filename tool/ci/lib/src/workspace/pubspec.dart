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

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// A dependency of a pubspec, as the CI needs to see it.
final class Dependency {
  /// The name of the package depended on.
  final String name;

  /// The section of the pubspec that declares it.
  final DependencySection section;

  /// Where pub fetches it from.
  final DependencySource source;

  /// The directory of a path dependency, relative to the repository root and
  /// with forward slashes, or null for any other source.
  final String? path;

  /// A dependency named [name], from the section [section].
  const Dependency({required this.name, required this.section, required this.source, this.path});
}

/// A section of a pubspec that lists dependencies.
enum DependencySection {
  /// `dependencies`, needed by the package at run time.
  dependencies('dependencies'),

  /// `dev_dependencies`, needed only by the tests and the tools.
  devDependencies('dev_dependencies'),

  /// `dependency_overrides`, which replace a dependency of the whole graph.
  overrides('dependency_overrides');

  /// The key of this section in `pubspec.yaml`.
  final String key;

  const DependencySection(this.key);
}

/// Where pub fetches a dependency from.
enum DependencySource {
  /// pub.dev or another package server.
  hosted,

  /// A directory of the same repository.
  path,

  /// A git repository.
  git,

  /// An SDK, such as `flutter` or `flutter_test`.
  sdk,
}

/// The parts of a `pubspec.yaml` the CI scripts read.
///
/// The CI needs the path dependencies to build the dependency graph of the
/// repository, the `flutter` SDK dependency to choose between the `dart` and
/// the `flutter` commands, and the test and generator dependencies to know
/// which steps a package needs.
///
/// ```dart
/// final pubspec = Pubspec.parse(
///   directory: 'packages/shared/analytika/foundation',
///   source: repository.read('packages/shared/analytika/foundation/pubspec.yaml'),
/// );
/// pubspec.isFlutterUsed; // true
/// ```
final class Pubspec {
  /// The directory of this pubspec, relative to the repository root.
  final String directory;

  /// The name of the package.
  final String name;

  /// The `version` field, or null when the pubspec has none.
  final String? version;

  /// The `publish_to` field, or null when the pubspec has none.
  final String? publishTo;

  /// Every dependency of every section.
  final List<Dependency> dependencies;

  /// The platforms of `flutter.plugin.platforms`, empty for a package that is
  /// not a Flutter plugin.
  final List<String> pluginPlatforms;

  /// Whether the `hooks` block asks for the encrypted database library, which
  /// the tests of the package then download.
  final bool isSqlite3mcUsed;

  /// The directories of the members of the pub workspace this pubspec is
  /// the root of, relative to the repository root, empty for a package.
  final List<String> workspaceMembers;

  /// A pubspec with the given fields, built by [Pubspec.parse] or by a test.
  const Pubspec({
    required this.directory,
    required this.name,
    required this.version,
    required this.publishTo,
    required this.dependencies,
    required this.pluginPlatforms,
    required this.isSqlite3mcUsed,
    this.workspaceMembers = const <String>[],
  });

  /// The pubspec in [source], found in [directory] (relative to the repository
  /// root, with forward slashes).
  ///
  /// Throws a [FormatException] when [source] is not a YAML map with a
  /// `name`.
  factory Pubspec.parse({required String directory, required String source}) {
    final document = loadYaml(source);
    if (document is! YamlMap) {
      throw FormatException('$directory/pubspec.yaml is not a YAML map.');
    }
    final name = document['name'];
    if (name is! String) {
      throw FormatException('$directory/pubspec.yaml has no name.');
    }
    final version = document['version'];
    final publishTo = document['publish_to'];
    return Pubspec(
      directory: directory,
      name: name,
      version: version?.toString(),
      publishTo: publishTo is String ? publishTo : null,
      dependencies: <Dependency>[
        for (final section in DependencySection.values)
          ..._dependencies(directory: directory, section: section, node: document[section.key]),
      ],
      pluginPlatforms: _pluginPlatforms(document),
      isSqlite3mcUsed: _usesSqlite3mc(document),
      workspaceMembers: _workspaceMembers(directory: directory, node: document['workspace']),
    );
  }

  /// Whether a section depends on the Flutter SDK.
  bool get isFlutterUsed => dependencies.any(
    (dependency) => dependency.source == DependencySource.sdk && dependency.section != DependencySection.overrides,
  );

  /// Whether this pubspec is the root of a pub workspace, whose members
  /// resolve together into the one `pubspec.lock` of its folder.
  bool get isWorkspaceRoot => workspaceMembers.isNotEmpty;

  /// Whether this package is a Flutter plugin with native code.
  bool get isPlugin => pluginPlatforms.isNotEmpty;

  /// Whether `publish_to: none` keeps this package off every package server.
  bool get isPrivate => publishTo == 'none';

  /// The directories this pubspec depends on through `path:`.
  Set<String> get pathDependencies => <String>{
    for (final dependency in dependencies)
      if (dependency.path != null) dependency.path!,
  };

  /// Whether a section other than `dependency_overrides` declares [package].
  bool dependsOn(String package) =>
      dependencies.any((dependency) => dependency.name == package && dependency.section != DependencySection.overrides);

  static List<Dependency> _dependencies({
    required String directory,
    required DependencySection section,
    required Object? node,
  }) {
    if (node is! YamlMap) return const <Dependency>[];
    final result = <Dependency>[];
    for (final entry in node.entries) {
      final name = entry.key.toString();
      final value = entry.value;
      if (value is YamlMap && value['path'] is String) {
        final relative = p.posix.normalize(p.posix.join(directory, value['path'] as String));
        result.add(Dependency(name: name, section: section, source: DependencySource.path, path: relative));
      } else if (value is YamlMap && value.containsKey('git')) {
        result.add(Dependency(name: name, section: section, source: DependencySource.git));
      } else if (value is YamlMap && value.containsKey('sdk')) {
        result.add(Dependency(name: name, section: section, source: DependencySource.sdk));
      } else {
        result.add(Dependency(name: name, section: section, source: DependencySource.hosted));
      }
    }
    return result;
  }

  static List<String> _workspaceMembers({required String directory, required Object? node}) {
    if (node is! YamlList) return const <String>[];
    return <String>[for (final member in node) p.posix.normalize(p.posix.join(directory, member.toString()))];
  }

  static List<String> _pluginPlatforms(YamlMap document) {
    final flutter = document['flutter'];
    if (flutter is! YamlMap) return const <String>[];
    final plugin = flutter['plugin'];
    if (plugin is! YamlMap) return const <String>[];
    final platforms = plugin['platforms'];
    if (platforms is! YamlMap) return const <String>[];
    return <String>[for (final key in platforms.keys) key.toString()];
  }

  static bool _usesSqlite3mc(YamlMap document) {
    final hooks = document['hooks'];
    if (hooks is! YamlMap) return false;
    final defines = hooks['user_defines'];
    if (defines is! YamlMap) return false;
    final sqlite3 = defines['sqlite3'];
    return sqlite3 is YamlMap && sqlite3['source'] == 'sqlite3mc';
  }
}
