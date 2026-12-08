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
import 'package:path/path.dart' as p;

/// Checks that the `lib/src` of a package is grouped by family, like
/// `packages/flutter/lib/src` of Flutter: only the family folders, no folder
/// deeper than three levels, and no runtime code that imports the tooling.
///
/// A package with such a tree extends it and names its folder and its
/// families; `AppSourcesCheck` and `ServicesSourcesCheck` are the two of the
/// repository. `tooling` holds what only runs at build time and uses
/// `dart:io` and the analyzer, so a runtime family that reached it would ship
/// code that cannot run on a phone.
///
/// ```dart
/// final class MySourcesCheck extends SourcesLayoutCheck {
///   const MySourcesCheck();
///
///   @override
///   String get name => 'my_package keeps lib/src by family';
///
///   @override
///   String get package => 'my_package';
///
///   @override
///   String get sources => 'packages/my_package/lib/src';
///
///   @override
///   List<String> get families => const <String>['core', 'tooling'];
///
///   @override
///   String get deepExample => 'core/models/user/';
/// }
/// ```
abstract base class SourcesLayoutCheck implements RepositoryCheck {
  /// A check of the `lib/src` of one package.
  const SourcesLayoutCheck();

  /// The family that runs at build time only, which no other family imports.
  static const String tooling = 'tooling';

  /// The most folders a file may have between `lib/src` and itself.
  static const int maxDepth = 3;

  /// The name of the package, as its `package:` URIs write it.
  String get package;

  /// The folder whose layout is checked, relative to the repository root.
  String get sources;

  /// The family folders that `lib/src` may hold.
  List<String> get families;

  /// The files that may sit in `lib/src` itself, outside any family.
  List<String> get rootFiles => const <String>[];

  /// A folder three levels deep, shown when a file is deeper.
  String get deepExample;

  @override
  List<Finding> run(Repository repository) => <Finding>[
    for (final path in repository.files())
      if (path.startsWith('$sources/'))
        ...check(path: path, read: repository.read),
  ];

  /// The findings of the file at [path], whose text [read] gives.
  List<Finding> check({
    required String path,
    required String Function(String path) read,
  }) {
    final parts = path.substring(sources.length + 1).split('/');
    if (parts.length == 1) {
      return rootFiles.contains(parts.single)
          ? const <Finding>[]
          : <Finding>[
              Finding(
                path: path,
                message:
                    'a file directly in $sources: move it into the folder of '
                    'its family (${families.join(', ')}).',
              ),
            ];
    }
    final family = parts.first;
    if (!families.contains(family)) {
      return <Finding>[
        Finding(
          path: path,
          message:
              '$family is not a family of $sources: use one of '
              '${families.join(', ')}.',
        ),
      ];
    }
    return <Finding>[
      if (parts.length - 1 > maxDepth)
        Finding(
          path: path,
          message:
              '${parts.length - 1} folders below $sources: keep at most '
              '$maxDepth, such as $deepExample.',
        ),
      if (family != tooling && path.endsWith('.dart'))
        ..._toolingImports(path: path, source: read(path)),
    ];
  }

  List<Finding> _toolingImports({
    required String path,
    required String source,
  }) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    return <Finding>[
      for (final directive in unit.directives.whereType<NamespaceDirective>())
        for (final uri in <String?>[
          directive.uri.stringValue,
          for (final configuration in directive.configurations)
            configuration.uri.stringValue,
        ])
          if (uri != null && _isTooling(from: path, uri: uri))
            Finding(
              path: path,
              line: unit.lineInfo.getLocation(directive.offset).lineNumber,
              message:
                  'imports $uri, which runs at build time only: a runtime '
                  'family never reaches $tooling.',
            ),
    ];
  }

  bool _isTooling({required String from, required String uri}) {
    final packageSources = 'package:$package/src/';
    final folder = '$sources/$tooling/';
    if (uri.startsWith(packageSources)) {
      return '$sources/${uri.substring(packageSources.length)}'.startsWith(
        folder,
      );
    }
    if (uri.contains(':')) return false;
    return p.posix
        .normalize(p.posix.join(p.posix.dirname(from), uri))
        .startsWith(folder);
  }
}
