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

import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:path/path.dart' as p;

/// Checks that no analyzer plugin of the repository depends on Flutter or on
/// a package with build hooks, even through other packages.
///
/// The analysis server compiles a plugin with `dart compile`, which refuses
/// both: the plugin then never loads and the editor shows no diagnostic. A
/// plugin is a package whose `dependencies` declare
/// `analysis_server_plugin`, such as `fiber_app_lints` in `fiber/app/lints`.
///
/// The check follows the `dependencies` of the plugin through the path
/// dependencies of the repository, and fails on a dependency on an SDK, on
/// one of [hookPackages], or on a package of the repository that has a
/// `hook/build.dart`. When the plugin has been resolved, it also reads its
/// `.dart_tool/package_config.json` and fails on every package there that
/// is Flutter or has a `hook/build.dart`, which catches a hosted package
/// that brings one of them.
///
/// ```dart
/// final check = AnalyzerPluginsCheck(Workspace.load(repository: repository));
/// check.run(repository); // empty while every plugin stays pure Dart
/// ```
final class AnalyzerPluginsCheck implements RepositoryCheck {
  /// The packages of the repository.
  final Workspace workspace;

  /// The package a plugin declares, which makes it a plugin.
  static const String pluginPackage = 'analysis_server_plugin';

  /// The hosted packages known to run build hooks.
  static const List<String> hookPackages = <String>[
    'jni',
    'objective_c',
    'sqlite3',
  ];

  /// The packages of the Flutter SDK.
  static const List<String> flutterPackages = <String>['flutter', 'sky_engine'];

  /// A check of [workspace].
  const AnalyzerPluginsCheck(this.workspace);

  @override
  String get name => 'The analyzer plugins need neither Flutter nor hooks';

  @override
  List<Finding> run(Repository repository) => <Finding>[
    for (final package in workspace.packages)
      if (_isPlugin(package.pubspec)) ...<Finding>[
        ..._declaredFindings(repository: repository, plugin: package),
        ..._resolvedFindings(repository: repository, plugin: package),
      ],
  ];

  static bool _isPlugin(Pubspec pubspec) => pubspec.dependencies.any(
    (dependency) =>
        dependency.name == pluginPackage &&
        dependency.section == DependencySection.dependencies,
  );

  List<Finding> _declaredFindings({
    required Repository repository,
    required Package plugin,
  }) {
    final findings = <Finding>[];
    final seen = <String>{plugin.path};
    final queue = <List<Pubspec>>[
      <Pubspec>[plugin.pubspec],
    ];
    while (queue.isNotEmpty) {
      final chain = queue.removeAt(0);
      final pubspec = chain.last;
      final through = chain.map((link) => link.name).join(' -> ');
      if (pubspec != plugin.pubspec &&
          repository.isFile('${pubspec.directory}/hook/build.dart')) {
        findings.add(
          _finding(plugin: plugin, reason: '$through has build hooks'),
        );
      }
      for (final dependency in pubspec.dependencies) {
        if (dependency.section != DependencySection.dependencies) continue;
        if (dependency.source == DependencySource.sdk) {
          findings.add(
            _finding(
              plugin: plugin,
              reason: '$through declares ${dependency.name} from an SDK',
            ),
          );
        } else if (hookPackages.contains(dependency.name)) {
          findings.add(
            _finding(
              plugin: plugin,
              reason:
                  '$through declares ${dependency.name}, which has build '
                  'hooks',
            ),
          );
        }
        final path = dependency.path;
        if (path == null || !seen.add(path)) continue;
        final next = _packageAt(path);
        if (next != null) queue.add(<Pubspec>[...chain, next.pubspec]);
      }
    }
    return findings;
  }

  List<Finding> _resolvedFindings({
    required Repository repository,
    required Package plugin,
  }) {
    final config = '${plugin.path}/.dart_tool/package_config.json';
    if (!repository.isFile(config)) return const <Finding>[];
    final folder = p.dirname(repository.absolute(config));
    final document = jsonDecode(repository.read(config));
    if (document is! Map<String, Object?>) return const <Finding>[];
    final packages = document['packages'];
    if (packages is! List<Object?>) return const <Finding>[];
    return <Finding>[
      for (final entry in packages.whereType<Map<String, Object?>>())
        if (_resolvedReason(entry: entry, folder: folder) case final reason?)
          _finding(plugin: plugin, reason: reason),
    ];
  }

  static String? _resolvedReason({
    required Map<String, Object?> entry,
    required String folder,
  }) {
    final name = entry['name'];
    final rootUri = entry['rootUri'];
    if (name is! String || rootUri is! String) return null;
    if (flutterPackages.contains(name)) {
      return 'its resolution holds $name, a package of Flutter';
    }
    final root = Uri.parse(rootUri);
    final directory = root.hasScheme
        ? root.toFilePath()
        : p.normalize(p.join(folder, root.toFilePath()));
    if (File(p.join(directory, 'hook', 'build.dart')).existsSync()) {
      return 'its resolution holds $name, which has build hooks';
    }
    return null;
  }

  Package? _packageAt(String path) {
    for (final package in workspace.packages) {
      if (package.path == path) return package;
    }
    return null;
  }

  static Finding _finding({required Package plugin, required String reason}) =>
      Finding(
        path: '${plugin.path}/pubspec.yaml',
        message:
            '${plugin.name} is an analyzer plugin, but $reason: the analysis '
            'server cannot compile it.',
      );
}
