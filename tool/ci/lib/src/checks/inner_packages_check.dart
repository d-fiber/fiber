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

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// Checks that the packages of the `packages/` folder are declared only by
/// `fiber_app`, `fiber_services` and the other packages of that folder, and
/// that the lists of those packages written in Dart match the folder.
///
/// The inner packages published on pub.dev, listed in [published], left the
/// folder but are still reached through the umbrella packages only, so they
/// count as inner packages too.
///
/// A package nested in the folder of an umbrella, such as the DevTools
/// extension in `fiber/app/devtools`, ships with that umbrella and may
/// declare them too. The example of the umbrella may not: it shows a
/// project. The packages of fiber forge, in `fiber/forge/`, may declare
/// them as well: they make the tool that designs a project, which no
/// project depends on.
///
/// A project reaches the inner packages through the umbrella packages only.
/// `fiber doctor` checks the pubspecs of a project with its own copy of the
/// list, since it cannot read this repository: this check keeps the copy in
/// step with the inner packages. The `import_through_umbrella` rule of
/// fiber_lint, published on its own, keeps a copy of its own.
final class InnerPackagesCheck implements RepositoryCheck {
  /// The packages of the repository.
  final Workspace workspace;

  /// The Dart files that declare the list `fiberInnerPackages`, relative to
  /// the repository root. A file missing from the repository is skipped.
  final List<String> listFiles;

  /// The inner packages published on pub.dev, which are no longer in
  /// [folder].
  final List<String> published;

  /// The folder of the inner packages.
  static const String folder = 'packages';

  /// The packages outside [folder] that may declare an inner package.
  static const List<String> umbrellas = <String>['fiber_app', 'fiber_services'];

  /// The folder of the packages of the tools, which may declare an inner
  /// package and which no project depends on.
  static const String toolsFolder = 'fiber/forge';

  /// The name of the list in each of [listFiles].
  static const String listName = 'fiberInnerPackages';

  /// A check of [workspace], whose lists are in [listFiles].
  const InnerPackagesCheck({
    required this.workspace,
    this.published = const <String>[
      'fiber_database',
      'fiber_env',
      'fiber_json',
      'fiber_lint',
      'fiber_log',
      'fiber_observable',
      'fiber_parity',
    ],
    this.listFiles = const <String>['fiber/cli/lib/src/project/layout/fiber_inner_packages.dart'],
  });

  @override
  String get name => 'Inner packages only in fiber_app and fiber_services';

  @override
  List<Finding> run(Repository repository) {
    final inner = <String>{
      for (final package in workspace.packages)
        if (package.path.startsWith('$folder/')) package.name,
      ...published,
    };
    final umbrellaPaths = <String>[
      for (final package in workspace.packages)
        if (umbrellas.contains(package.name)) package.path,
    ];
    return <Finding>[
      for (final package in workspace.packages)
        if (!_shippedByUmbrella(package: package, umbrellaPaths: umbrellaPaths))
          for (final pubspec in <Pubspec>[package.pubspec, ?package.example])
            ..._declarations(pubspec: pubspec, inner: inner),
      for (final path in listFiles)
        if (repository.isFile(path)) ...listFindings(path: path, source: repository.read(path), inner: inner),
    ];
  }

  /// The findings of the list in the file at [path], whose text is
  /// [source], against the packages [inner] of the folder.
  List<Finding> listFindings({required String path, required String source, required Set<String> inner}) {
    final listed = _listed(source);
    if (listed == null) {
      return <Finding>[Finding(path: path, message: 'declares no list $listName.')];
    }
    return <Finding>[
      for (final name in inner.difference(listed).toList()..sort())
        Finding(path: path, message: '$listName misses $name, an inner package.'),
      for (final name in listed.difference(inner).toList()..sort())
        Finding(path: path, message: '$listName holds $name, which is not an inner package.'),
    ];
  }

  static bool _shippedByUmbrella({required Package package, required List<String> umbrellaPaths}) =>
      umbrellaPaths.any((path) => package.path.startsWith('$path/'));

  List<Finding> _declarations({required Pubspec pubspec, required Set<String> inner}) {
    final directory = pubspec.directory;
    if (directory.startsWith('$folder/') || directory.startsWith('$toolsFolder/') || umbrellas.contains(pubspec.name)) {
      return const <Finding>[];
    }
    return <Finding>[
      for (final dependency in pubspec.dependencies)
        if (inner.contains(dependency.name))
          Finding(
            path: '$directory/pubspec.yaml',
            message:
                '${dependency.section.key} declares ${dependency.name}, an '
                'inner package that only fiber_app and fiber_services '
                'declare.',
          ),
    ];
  }

  static Set<String>? _listed(String source) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    for (final declaration in unit.declarations.whereType<TopLevelVariableDeclaration>()) {
      for (final variable in declaration.variables.variables) {
        final value = variable.initializer;
        if (variable.name.lexeme == listName && value is ListLiteral) {
          return <String>{
            for (final element in value.elements)
              if (element is SimpleStringLiteral) element.value,
          };
        }
      }
    }
    return null;
  }
}
