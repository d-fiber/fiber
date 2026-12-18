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

import 'dart:math' as math;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:path/path.dart' as p;

/// Checks that no folder of the `lib/src` of a package reaches itself again
/// through its imports: when `a/` imports `b/`, nothing in `b/`, nor in what
/// `b/` imports, may import `a/`.
///
/// Folders that import one another can only be read, tested and moved
/// together, so they are one folder in disguise. The fix is to move the files
/// they share down into a folder they all import, or to merge the folders
/// that cannot stand apart.
///
/// Each cycle gives one finding, with its folders and one import for each
/// step from a folder to another, on the import of the first step. A package with such
/// a rule extends this class and names its folder; `AppFolderCyclesCheck` is
/// the one of the repository.
///
/// ```dart
/// final class MyFolderCyclesCheck extends FolderCyclesCheck {
///   const MyFolderCyclesCheck();
///
///   @override
///   String get name => 'my_package has no folder cycle';
///
///   @override
///   String get package => 'my_package';
///
///   @override
///   String get sources => 'packages/my_package/lib/src';
/// }
/// ```
abstract base class FolderCyclesCheck implements RepositoryCheck {
  /// A check of the folders of the `lib/src` of one package.
  const FolderCyclesCheck();

  /// The name of the package, as its `package:` URIs write it.
  String get package;

  /// The folder whose subfolders are checked, relative to the repository root.
  String get sources;

  @override
  List<Finding> run(Repository repository) {
    final imports = <FolderImport>[
      for (final path in repository.files())
        if (path.startsWith('$sources/') && path.endsWith('.dart'))
          ..._importsOf(path: path, source: repository.read(path)),
    ];
    return <Finding>[for (final cycle in _cyclesOf(imports)) _findingOf(cycle)];
  }

  List<FolderImport> _importsOf({required String path, required String source}) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    final from = p.posix.dirname(path);
    return <FolderImport>[
      for (final directive in unit.directives.whereType<NamespaceDirective>())
        for (final uri in <String?>[
          directive.uri.stringValue,
          for (final configuration in directive.configurations) configuration.uri.stringValue,
        ])
          if (_targetOf(path: path, uri: uri) case final target? when p.posix.dirname(target) != from)
            FolderImport(path: path, line: unit.lineInfo.getLocation(directive.offset).lineNumber, target: target),
    ];
  }

  String? _targetOf({required String path, required String? uri}) {
    if (uri == null) return null;
    final packageSources = 'package:$package/src/';
    if (uri.startsWith(packageSources)) return '$sources/${uri.substring(packageSources.length)}';
    if (uri.contains(':')) return null;
    final target = p.posix.normalize(p.posix.join(p.posix.dirname(path), uri));
    return target.startsWith('$sources/') ? target : null;
  }

  List<List<FolderImport>> _cyclesOf(List<FolderImport> imports) {
    final byFolder = <String, List<FolderImport>>{};
    for (final folderImport in imports) {
      byFolder.putIfAbsent(folderImport.folder, () => <FolderImport>[]).add(folderImport);
    }
    final components = _StrongComponents(byFolder)..search();
    return <List<FolderImport>>[
      for (final folders in components.cycles)
        <FolderImport>[
          for (final folderImport in imports)
            if (folders.contains(folderImport.folder) && folders.contains(folderImport.targetFolder)) folderImport,
        ],
    ];
  }

  Finding _findingOf(List<FolderImport> cycle) {
    final steps = <String, FolderImport>{};
    for (final folderImport in cycle) {
      steps.putIfAbsent('${folderImport.folder} -> ${folderImport.targetFolder}', () => folderImport);
    }
    final keys = steps.keys.toList()..sort();
    final ordered = <FolderImport>[for (final key in keys) steps[key]!];
    final folders = <String>{for (final folderImport in cycle) folderImport.folder}.map(_shortName).toList()..sort();
    final first = ordered.first;
    return Finding(
      path: first.path,
      line: first.line,
      message:
          'the folders ${folders.join(', ')} of $sources import one another '
          '(${ordered.map(_describe).join('; ')}): move the files they '
          'share into a folder they all import, or merge the folders that '
          'cannot stand apart.',
    );
  }

  String _describe(FolderImport folderImport) =>
      '${_shortName(folderImport.folder)} -> ${_shortName(folderImport.targetFolder)} '
      'in ${p.posix.basename(folderImport.path)}';

  String _shortName(String folder) => folder == sources ? '.' : folder.substring(sources.length + 1);
}

/// An import, from the file at [path], of a file of another folder of the
/// same `lib/src`.
final class FolderImport {
  /// The importing file, relative to the repository root.
  final String path;

  /// The line of the import in [path], from 1.
  final int line;

  /// The imported file, relative to the repository root.
  final String target;

  /// An import at [line] of [path] of the file at [target].
  const FolderImport({required this.path, required this.line, required this.target});

  /// The folder of [path].
  String get folder => p.posix.dirname(path);

  /// The folder of [target].
  String get targetFolder => p.posix.dirname(target);
}

/// The strongly connected components of the folder graph, found with the
/// algorithm of Tarjan: every folder of a component reaches every other one.
final class _StrongComponents {
  final Map<String, List<FolderImport>> _importsByFolder;
  final Map<String, int> _order = <String, int>{};
  final Map<String, int> _lowest = <String, int>{};
  final List<String> _stack = <String>[];
  final Set<String> _onStack = <String>{};

  /// The components of more than one folder, in the order the search closes
  /// them.
  final List<Set<String>> cycles = <Set<String>>[];

  _StrongComponents(this._importsByFolder);

  void search() {
    final folders = _importsByFolder.keys.toList()..sort();
    for (final folder in folders) {
      if (!_order.containsKey(folder)) _visit(folder);
    }
  }

  void _visit(String folder) {
    _order[folder] = _order.length;
    _lowest[folder] = _order[folder]!;
    _stack.add(folder);
    _onStack.add(folder);
    final targets = <String>{
      for (final folderImport in _importsByFolder[folder] ?? const <FolderImport>[]) folderImport.targetFolder,
    }.toList()..sort();
    for (final target in targets) {
      if (!_order.containsKey(target)) {
        _visit(target);
        _lowest[folder] = math.min(_lowest[folder]!, _lowest[target]!);
      } else if (_onStack.contains(target)) {
        _lowest[folder] = math.min(_lowest[folder]!, _order[target]!);
      }
    }
    if (_lowest[folder] != _order[folder]) return;
    final component = <String>{};
    while (true) {
      final member = _stack.removeLast();
      _onStack.remove(member);
      component.add(member);
      if (member == folder) break;
    }
    if (component.length > 1) cycles.add(component);
  }
}
