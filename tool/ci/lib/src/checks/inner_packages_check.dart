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

/// Checks that the inner packages, those `fiber_app`, `fiber_app_services`
/// and `fiber_backend` are made of, are declared only by the umbrellas, and
/// that the lists of those packages written in Dart match [inner].
///
/// A project reaches each inner package through the umbrella packages only:
/// an app through `fiber_app`, its services through `fiber_app_services`,
/// and its backend through `fiber_backend`.
///
/// A package nested in the folder of an umbrella, such as the DevTools
/// extension in `targets/app/devtools`, ships with that umbrella and may
/// declare them too. The example of the umbrella may not: it shows a
/// project. The packages of fiber forge, in `fiber/forge/`, may declare
/// them as well: they make the tool that designs a project, which no
/// project depends on. So may the analyzer plugins in `lints/` and their
/// examples: they are built on fiber_lint, and a project turns them on
/// through the umbrellas, never as a dependency. So may the inner packages
/// themselves, in `packages/`, with their examples and test fixtures: they
/// build on each other, and the umbrellas bring them to a project. So may
/// the services packages in `services/` and their examples, but for the
/// example of the umbrella `fiber_app_services`: they are packages of the
/// framework, built on the inner packages, not projects.
///
/// `fiber doctor` checks the pubspecs of a project with its own copy of the
/// list, since it cannot read this repository: this check keeps the copy in
/// step with [inner]. The `import_through_umbrella` rule of fiber_lint,
/// published on its own, keeps a copy of its own.
final class InnerPackagesCheck implements RepositoryCheck {
  /// The packages of the repository.
  final Workspace workspace;

  /// The Dart files that declare the list `fiberInnerPackages`, relative to
  /// the repository root. A file missing from the repository is skipped.
  final List<String> listFiles;

  /// The inner packages.
  final List<String> inner;

  /// The packages that may declare an inner package.
  static const List<String> umbrellas = <String>['fiber_app', 'fiber_app_services', 'fiber_backend'];

  /// The folder of the packages of the tools, which may declare an inner
  /// package and which no project depends on.
  static const String toolsFolder = 'fiber/forge';

  /// The folder of the analyzer plugins, which may declare an inner package
  /// and which a project turns on through the umbrellas.
  static const String pluginsFolder = 'lints';

  /// The folder of the inner packages, which build on each other.
  static const String innerFolder = 'packages';

  /// The folder of the services packages, which build on the inner
  /// packages, as `fiber_app_services` does.
  static const String servicesFolder = 'services';

  /// The name of the list in each of [listFiles].
  static const String listName = 'fiberInnerPackages';

  /// A check of [workspace], whose lists are in [listFiles].
  const InnerPackagesCheck({
    required this.workspace,
    this.inner = const <String>[
      'fiber_analytika',
      'fiber_app_analytika',
      'fiber_app_network_media',
      'fiber_database',
      'fiber_env',
      'fiber_json',
      'fiber_lint',
      'fiber_log',
      'fiber_network_media',
      'fiber_observable',
      'fiber_parity',
      'fiber_services_analytika',
      'fiber_services_network_media',
    ],
    this.listFiles = const <String>['fiber/cli/lib/src/project/layout/fiber_inner_packages.dart'],
  });

  @override
  String get name => 'Inner packages only in fiber_app, fiber_app_services and fiber_backend';

  @override
  List<Finding> run(Repository repository) {
    final names = inner.toSet();
    final umbrellaPaths = <String>[
      for (final package in workspace.packages)
        if (umbrellas.contains(package.name)) package.path,
    ];
    return <Finding>[
      for (final package in workspace.packages)
        if (!_shippedByUmbrella(package: package, umbrellaPaths: umbrellaPaths))
          for (final pubspec in <Pubspec>[package.pubspec, ?package.example])
            ..._declarations(pubspec: pubspec, inner: names, umbrellaPaths: umbrellaPaths),
      for (final path in listFiles)
        if (repository.isFile(path)) ...listFindings(path: path, source: repository.read(path), inner: names),
    ];
  }

  /// The findings of the list in the file at [path], whose text is
  /// [source], against the inner packages [inner].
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

  List<Finding> _declarations({
    required Pubspec pubspec,
    required Set<String> inner,
    required List<String> umbrellaPaths,
  }) {
    final directory = pubspec.directory;
    final isUmbrellaExample = umbrellaPaths.any((path) => directory.startsWith('$path/'));
    if (directory.startsWith('$toolsFolder/') ||
        directory.startsWith('$pluginsFolder/') ||
        directory.startsWith('$innerFolder/') ||
        (directory.startsWith('$servicesFolder/') && !isUmbrellaExample) ||
        umbrellas.contains(pubspec.name)) {
      return const <Finding>[];
    }
    return <Finding>[
      for (final dependency in pubspec.dependencies)
        if (inner.contains(dependency.name))
          Finding(
            path: '$directory/pubspec.yaml',
            message:
                '${dependency.section.key} declares ${dependency.name}, an '
                'inner package that only fiber_app, fiber_app_services and '
                'fiber_backend declare.',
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
