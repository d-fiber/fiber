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

import 'dart:io';

import 'package:path/path.dart' as p;

/// A git working tree whose files the CI scripts read, with the clones of
/// the packages of Fiber mounted in it.
///
/// Each package of Fiber lives in a repository of its own, cloned beside
/// this one by `tool/dev/clone.sh` under a short folder, such as `app` for
/// `fiber_app` and `lints/app` for `fiber_app_lints`. [mounts] puts each
/// clone back at the folder the rules know it by, such as `fiber_app` at
/// `fiber/app`, so that one rule reads every package at once. A clone still
/// at the folder named like its repository, such as `fiber_app`, is read too.
///
/// Every path this class takes or returns is relative to [root] and uses
/// forward slashes, on Windows too, so that it can be compared with the paths
/// git prints and with the paths written in a pubspec.
///
/// ```dart
/// final repository = Repository.locate();
/// final pubspecs = repository.files().where(
///   (path) => path.endsWith('/pubspec.yaml'),
/// );
/// ```
final class Repository {
  /// The folder each clone of a package of Fiber is mounted at, from
  /// [root], and the name of its repository, cloned beside [root].
  static const Map<String, String> packageClones = <String, String>{
    'fiber/app': 'fiber_app',
    'fiber/app/lints': 'fiber_app_lints',
    'fiber/services': 'fiber_services',
    'fiber/services/lints': 'fiber_services_lints',
    'fiber/cli': 'fiber_cli',
    'fiber/forge': 'fiber_forge',
  };

  /// The folder each repository of [packageClones] is cloned at, from the
  /// folder that holds this repository.
  static const Map<String, String> cloneFolders = <String, String>{
    'fiber_app': 'app',
    'fiber_app_lints': 'lints/app',
    'fiber_services': 'services',
    'fiber_services_lints': 'lints/services',
    'fiber_cli': 'cli',
    'fiber_forge': 'forge',
  };

  /// The absolute directory of the working tree.
  final String root;

  /// The absolute directory of each clone, by the folder it is mounted at.
  final Map<String, String> mounts;

  /// A repository whose working tree is at [root], an absolute directory,
  /// with the clones of [mounts].
  Repository(this.root, {this.mounts = const <String, String>{}});

  /// The repository that holds [directory], or the current directory when it
  /// is null.
  ///
  /// Throws a [StateError] when the directory is not inside a git working
  /// tree.
  factory Repository.locate([String? directory]) {
    final result = Process.runSync('git', <String>[
      'rev-parse',
      '--show-toplevel',
    ], workingDirectory: directory ?? Directory.current.path);
    if (result.exitCode != 0) {
      throw StateError('Not inside a git working tree: ${result.stderr}');
    }
    final root = p.normalize((result.stdout as String).trim());
    final mounts = <String, String>{};
    for (final MapEntry(key: folder, value: name) in packageClones.entries) {
      final clone = _cloneOf(parent: p.dirname(root), name: name);
      if (clone != null) mounts[folder] = clone;
    }
    return Repository(root, mounts: mounts);
  }

  /// The clone of the repository [name] in [parent]: at its short folder of
  /// [cloneFolders], else at the folder named like the repository, else null.
  ///
  /// A git worktree counts as a clone: its `.git` is a file, not a folder.
  static String? _cloneOf({required String parent, required String name}) {
    final candidates = <String>[
      p.joinAll(<String>[parent, ...cloneFolders[name]!.split('/')]),
      p.join(parent, name),
    ];
    for (final candidate in candidates) {
      if (FileSystemEntity.typeSync(p.join(candidate, '.git')) != FileSystemEntityType.notFound) return candidate;
    }
    return null;
  }

  /// The files of the working tree that git tracks or would track.
  ///
  /// It holds the committed files and the new files that `.gitignore` does not
  /// exclude, so `build/`, `.dart_tool/` and `pubspec.lock` never appear. A
  /// tracked file deleted from the disk is left out.
  List<String> files() {
    final paths = <String>[
      ..._listed(root),
      for (final MapEntry(key: folder, value: clone) in mounts.entries)
        for (final path in _listed(clone)) '$folder/$path',
    ];
    return paths.where((path) => File(absolute(path)).existsSync()).toSet().toList()..sort();
  }

  /// The absolute path of [relativePath], inside the clone mounted at its
  /// longest folder.
  String absolute(String relativePath) {
    final folder = mounts.keys
        .where((folder) => relativePath == folder || relativePath.startsWith('$folder/'))
        .fold<String?>(null, (longest, folder) => longest == null || folder.length > longest.length ? folder : longest);
    if (folder == null) return p.join(root, relativePath);
    return p.join(mounts[folder]!, relativePath.substring(folder.length).replaceFirst(RegExp('^/'), ''));
  }

  List<String> _listed(String folder) {
    final output = _gitIn(
      folder: folder,
      arguments: <String>['ls-files', '--cached', '--others', '--exclude-standard', '-z'],
    );
    return output.split('\u0000').where((path) => path.isNotEmpty).toList();
  }

  /// Whether [relativePath] exists as a file.
  bool isFile(String relativePath) => File(absolute(relativePath)).existsSync();

  /// Whether [relativePath] is a symbolic link, which the checks never follow.
  bool isLink(String relativePath) => FileSystemEntity.isLinkSync(absolute(relativePath));

  /// Whether [relativePath] exists as a directory.
  bool isDirectory(String relativePath) => Directory(absolute(relativePath)).existsSync();

  /// The text of the file at [relativePath], with Windows line endings turned
  /// into `\n`.
  String read(String relativePath) => File(absolute(relativePath)).readAsStringSync().replaceAll('\r\n', '\n');

  /// Whether [revision] names a commit that this clone holds.
  ///
  /// It is false for the all-zero commit GitHub sends as the previous commit of
  /// a new branch, and for a commit that a force push removed.
  bool hasCommit(String revision) {
    if (RegExp(r'^0+$').hasMatch(revision)) return false;
    final result = Process.runSync('git', <String>['cat-file', '-e', '$revision^{commit}'], workingDirectory: root);
    return result.exitCode == 0;
  }

  /// The files that differ between [base] and [head].
  ///
  /// When [isSinceMergeBase] is true, the diff starts at the last commit that
  /// [base] and [head] share, so it holds only the changes made on the branch
  /// of [head], like the files tab of a pull request.
  List<String> changedFiles({required String base, required String head, bool isSinceMergeBase = false}) {
    final range = isSinceMergeBase ? '$base...$head' : '$base..$head';
    final output = _git(<String>['diff', '--name-only', '-z', range]);
    return output.split('\u0000').where((path) => path.isNotEmpty).toList()..sort();
  }

  /// The text of [relativePath] as it was in [revision], or null when the file
  /// did not exist in that commit.
  String? readAt({required String revision, required String relativePath}) {
    final result = Process.runSync('git', <String>['show', '$revision:$relativePath'], workingDirectory: root);
    if (result.exitCode != 0) return null;
    return (result.stdout as String).replaceAll('\r\n', '\n');
  }

  /// Whether the tag [name] exists in this clone.
  bool hasTag(String name) {
    final result = Process.runSync('git', <String>[
      'rev-parse',
      '-q',
      '--verify',
      'refs/tags/$name',
    ], workingDirectory: root);
    return result.exitCode == 0;
  }

  String _git(List<String> arguments) => _gitIn(folder: root, arguments: arguments);

  String _gitIn({required String folder, required List<String> arguments}) {
    final result = Process.runSync('git', arguments, workingDirectory: folder);
    if (result.exitCode != 0) {
      throw ProcessException('git', arguments, (result.stderr as String).trim(), result.exitCode);
    }
    return result.stdout as String;
  }
}
