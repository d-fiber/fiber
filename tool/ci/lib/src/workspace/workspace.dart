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

import 'dart:collection';

import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:path/path.dart' as p;

/// A package of the repository with its example app, if it has one.
final class Package {
  /// The pubspec of the package itself.
  final Pubspec pubspec;

  /// The pubspec of `example/`, or null when the package has no example app.
  final Pubspec? example;

  /// The package of [pubspec], whose example has the pubspec [example].
  const Package({required this.pubspec, this.example});

  /// The name of the package.
  String get name => pubspec.name;

  /// The directory of the package, relative to the repository root.
  String get path => pubspec.directory;

  /// The directories the package or its example depend on through `path:`,
  /// the package itself left out.
  Set<String> get pathDependencies =>
      <String>{...pubspec.pathDependencies, ...?example?.pathDependencies}..remove(path);

  /// Whether [file], relative to the repository root, is inside this package.
  bool contains(String file) => file.startsWith('$path/');
}

/// The packages of the repository and the path dependencies between them.
///
/// A package is a directory with a `pubspec.yaml`. A `pubspec.yaml` in the
/// `example/` folder of a package is the example of that package, not a
/// package of its own: a change in the example tests the package, and a path
/// dependency of the example counts as a dependency of the package.
///
/// The root of a pub workspace, a `pubspec.yaml` that lists its members
/// under `workspace:`, such as `fiber/forge`, is not a package: it holds no
/// code, only the `pubspec.lock` its members share. A change to one of its
/// files tests every member.
///
/// ```dart
/// final workspace = Workspace.load(Repository.locate());
/// workspace.dependentsOf(<Package>{workspace.named('fiber_analytika_foundation')!});
/// // analytika, fiber_services, fiber_app...
/// ```
final class Workspace {
  /// Every package, sorted by path.
  final List<Package> packages;

  /// The roots of the pub workspaces, sorted by path.
  final List<Pubspec> workspaceRoots;

  /// A workspace of [packages] and of the pub workspaces [workspaceRoots],
  /// each sorted by path.
  Workspace(List<Package> packages, {List<Pubspec> workspaceRoots = const <Pubspec>[]})
    : packages = List<Package>.unmodifiable(packages.toList()..sort((a, b) => a.path.compareTo(b.path))),
      workspaceRoots = List<Pubspec>.unmodifiable(
        workspaceRoots.toList()..sort((a, b) => a.directory.compareTo(b.directory)),
      );

  /// The workspace of [repository], read from every `pubspec.yaml` it holds.
  ///
  /// The pubspecs under [ignoredDirectories] are left out, so that the CI
  /// tool itself is not one of the packages it tests.
  factory Workspace.load({
    required Repository repository,
    List<String> ignoredDirectories = const <String>['tool/ci'],
  }) {
    final directories =
        <String>[
              for (final file in repository.files())
                if (p.posix.basename(file) == 'pubspec.yaml') p.posix.dirname(file),
            ]
            .where((directory) => directory != '.')
            .where(
              (directory) =>
                  !ignoredDirectories.any((ignored) => directory == ignored || directory.startsWith('$ignored/')),
            );
    final pubspecs = <String, Pubspec>{
      for (final directory in directories)
        directory: Pubspec.parse(directory: directory, source: repository.read('$directory/pubspec.yaml')),
    };
    final packages = <Package>[];
    final workspaceRoots = <Pubspec>[];
    for (final directory in pubspecs.keys) {
      final pubspec = pubspecs[directory]!;
      final isExample = p.posix.basename(directory) == 'example' && pubspecs.containsKey(p.posix.dirname(directory));
      if (pubspec.isWorkspaceRoot) {
        workspaceRoots.add(pubspec);
      } else if (!isExample) {
        packages.add(Package(pubspec: pubspec, example: pubspecs['$directory/example']));
      }
    }
    return Workspace(packages, workspaceRoots: workspaceRoots);
  }

  /// The package named [name], or null when there is none.
  Package? named(String name) {
    for (final package in packages) {
      if (package.name == name) return package;
    }
    return null;
  }

  /// The package whose directory holds [file], or null for a file outside
  /// every package.
  ///
  /// When packages are nested, the deepest one wins.
  Package? ownerOf(String file) {
    Package? owner;
    for (final package in packages) {
      if (package.contains(file) && (owner == null || package.path.length > owner.path.length)) {
        owner = package;
      }
    }
    return owner;
  }

  /// The members of the pub workspace whose root folder directly holds
  /// [file], such as its `pubspec.yaml` or `pubspec.lock`, or an empty list
  /// for a file of no workspace root.
  List<Package> workspaceMembersOf(String file) {
    final directory = p.posix.dirname(file);
    return <Package>[
      for (final root in workspaceRoots)
        if (root.directory == directory)
          for (final package in packages)
            if (root.workspaceMembers.contains(package.path)) package,
    ];
  }

  /// The packages that [package] depends on through `path:`.
  List<Package> dependenciesOf(Package package) => <Package>[
    for (final other in packages)
      if (package.pathDependencies.contains(other.path)) other,
  ];

  /// The packages that depend on one of [seeds], directly or through other
  /// packages, mapped to the seed they were reached from.
  ///
  /// The seeds themselves are not in the result.
  Map<Package, Package> dependentsOf(Set<Package> seeds) {
    final reached = <Package, Package>{};
    final queue = Queue<_Visit>.of(<_Visit>[for (final seed in seeds) _Visit(package: seed, origin: seed)]);
    while (queue.isNotEmpty) {
      final visit = queue.removeFirst();
      for (final candidate in packages) {
        if (seeds.contains(candidate) || reached.containsKey(candidate)) {
          continue;
        }
        if (candidate.pathDependencies.contains(visit.package.path)) {
          reached[candidate] = visit.origin;
          queue.add(_Visit(package: candidate, origin: visit.origin));
        }
      }
    }
    return reached;
  }
}

/// A package reached while walking the dependents, with the seed it came from.
final class _Visit {
  final Package package;
  final Package origin;

  const _Visit({required this.package, required this.origin});
}
