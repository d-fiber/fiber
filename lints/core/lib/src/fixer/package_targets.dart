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

import 'package:fiber_lint/src/error/common_lints_error_code.dart';
import 'package:fiber_lint/src/error/common_lints_exception.dart';
import 'package:path/path.dart' as p;

/// The files and folders of a package that the fix or the check is given,
/// read from the root of the package.
///
/// ```dart
/// final targets = PackageTargets(directory);
/// final roots = targets.resolve(<String>['lib/tasks']);
/// if (PackageTargets.isTarget(path: file, roots: roots)) { ... }
/// ```
final class PackageTargets {
  /// The root of the package.
  final Directory directory;

  /// The targets of the package in [directory].
  const PackageTargets(this.directory);

  /// The root of the package, its links resolved.
  String get root => resolved(p.normalize(directory.absolute.path));

  /// The absolute paths of [targets], relative to [directory].
  ///
  /// Throws a [CommonLintsException] when a target does not exist or is
  /// out of the package.
  List<String> resolve(List<String> targets) => <String>[for (final target in targets) _absolute(target)];

  String _absolute(String target) {
    final path = p.normalize(p.absolute(directory.path, target));
    if (FileSystemEntity.typeSync(path) == FileSystemEntityType.notFound) {
      throw CommonLintsException(
        code: CommonLintsErrorCode.targetNotFound,
        message: '$target does not exist in ${directory.path}.',
      );
    }
    final packageRoot = root;
    final resolvedPath = resolved(path);
    if (resolvedPath != packageRoot && !p.isWithin(packageRoot, resolvedPath)) {
      throw CommonLintsException(
        code: CommonLintsErrorCode.targetOutsidePackage,
        message: '$target is not inside the package ${directory.path}: only its own files are read.',
      );
    }
    return path;
  }

  /// Whether [path], its links resolved, is a file of the package.
  bool isInPackage(String path) => p.isWithin(root, resolved(path));

  /// [path] with its links resolved, or [path] itself when it cannot be.
  static String resolved(String path) {
    try {
      return p.normalize(File(path).resolveSymbolicLinksSync());
    } on FileSystemException {
      return path;
    }
  }

  /// Whether [path] is one of [roots] or inside one, or [roots] is empty:
  /// the whole package.
  static bool isTarget({required String path, required List<String> roots}) =>
      roots.isEmpty || roots.any((root) => root == path || p.isWithin(root, path));
}
