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

import 'package:fiber_lint/src/error/common_lints_error_code.dart';
import 'package:fiber_lint/src/error/common_lints_exception.dart';
import 'package:fiber_lint/src/fixer/package_options.dart';
import 'package:fiber_lint/src/fixer/reported_diagnostic.dart';
import 'package:glob/glob.dart';
import 'package:path/path.dart' as p;

/// The diagnostics `dart analyze` reports in a package, the rules of the
/// analyzer plugins included.
///
/// It runs the `dart` that runs this program, so the fix uses the SDK of the
/// project.
///
/// The analysis server sends the diagnostics of the plugins as they come,
/// and `dart analyze` may stop before the last ones when it analyzes more
/// than one context root: when the package holds another package, as its
/// `example/`, or when it is given several folders. The plugin then starts
/// its analysis again for each root. So a package that holds no other one
/// is analyzed in one run, and one that does is analyzed folder by folder,
/// one context root each, without the packages it holds. The whole
/// analysis is made again until two in a row give the same diagnostics.
/// Each package it holds, as its `example/`, is then analyzed the same
/// way from its own folder, so the diagnostics cover every file as one run
/// of `dart analyze` on the whole folder would.
final class AnalysisRun {
  /// The most runs of `dart analyze` before the diagnostics are given up as
  /// unstable.
  static const int maxRuns = 5;

  /// The folders that are not code of the package: hidden folders, as
  /// `.dart_tool`, and the output of a build.
  static const List<String> skippedFolders = <String>['build'];

  /// The package analyzed.
  final Directory directory;

  /// A run in [directory], the root of a package.
  const AnalysisRun(this.directory);

  /// Every diagnostic of the package and of the packages it holds, once two
  /// runs of `dart analyze` in a row agree on those of each package.
  ///
  /// Throws a [CommonLintsException] when `dart analyze` fails, or when no
  /// two runs in a row agree within [maxRuns].
  Future<List<ReportedDiagnostic>> diagnostics() async => <ReportedDiagnostic>[
    ...await _ownDiagnostics(),
    for (final package in nestedPackagesOf(directory)) ...await AnalysisRun(package).diagnostics(),
  ];

  /// The packages [root] holds, the nearest ones only, sorted: the folders
  /// below it with a `pubspec.yaml`, out of hidden folders, the
  /// [skippedFolders] and the paths the `analyzer: exclude` of [root] leaves
  /// out, as `dart analyze` does. Each one finds those it holds itself.
  static List<Directory> nestedPackagesOf(Directory root) {
    final packages = <Directory>[];
    _addNestedPackages(folder: root, root: root, globs: excludedGlobsOf(root), packages: packages);
    return packages;
  }

  static void _addNestedPackages({
    required Directory folder,
    required Directory root,
    required List<Glob> globs,
    required List<Directory> packages,
  }) {
    final folders = folder.listSync(followLinks: false).whereType<Directory>().toList()
      ..sort((first, second) => first.path.compareTo(second.path));
    for (final entry in folders) {
      final name = p.basename(entry.path);
      if (name.startsWith('.') || skippedFolders.contains(name)) continue;
      if (isExcluded(path: entry.path, package: root, globs: globs)) continue;
      if (_isPackage(entry)) {
        packages.add(entry);
      } else {
        _addNestedPackages(folder: entry, root: root, globs: globs, packages: packages);
      }
    }
  }

  /// The diagnostics of the package itself, without the packages it holds
  /// and the files its `analyzer: exclude` leaves out: a folder with its own
  /// `analysis_options.yaml` is a context root of its own, which these
  /// globs do not reach when it is analyzed alone.
  Future<List<ReportedDiagnostic>> _ownDiagnostics() async {
    final globs = excludedGlobsOf(directory);
    return <ReportedDiagnostic>[
      for (final diagnostic in await _stableDiagnostics())
        if (!isExcluded(path: diagnostic.path, package: directory, globs: globs)) diagnostic,
    ];
  }

  Future<List<ReportedDiagnostic>> _stableDiagnostics() async {
    final runs = _isHoldingPackage(directory)
        ? <List<String>>[
            for (final target in targetsOf(directory)) <String>[target],
          ]
        : const <List<String>>[<String>[]];
    var last = await _analyze(runs);
    for (var run = 1; run < maxRuns; run++) {
      final next = await _analyze(runs);
      if (isSame(first: last, second: next)) return next;
      last = next;
    }
    throw CommonLintsException(
      code: CommonLintsErrorCode.analysisFailed,
      message:
          'dart analyze gave other diagnostics on each of $maxRuns runs in ${directory.path}, so the fix cannot '
          'trust them. Run it again; if it keeps failing, clear the analysis cache in ~/.dartServer.',
    );
  }

  /// The folders and the Dart files of the package in [root] that the
  /// analysis names, relative to it, sorted: every entry but the packages it
  /// holds, found by their `pubspec.yaml`, hidden entries, the
  /// [skippedFolders], the paths the `analyzer: exclude` of [root] leaves
  /// out and the folders without a Dart file. A folder that holds a package
  /// is named by its entries; [nestedPackagesOf] gives the packages.
  static List<String> targetsOf(Directory root) {
    final targets = <String>[];
    _addTargets(folder: root, root: root, globs: excludedGlobsOf(root), targets: targets);
    return targets;
  }

  static void _addTargets({
    required Directory folder,
    required Directory root,
    required List<Glob> globs,
    required List<String> targets,
  }) {
    final entries = folder.listSync(followLinks: false)..sort((first, second) => first.path.compareTo(second.path));
    for (final entry in entries) {
      final name = p.basename(entry.path);
      if (name.startsWith('.') || isExcluded(path: entry.path, package: root, globs: globs)) continue;
      if (entry is File && name.endsWith('.dart')) {
        targets.add(p.relative(entry.path, from: root.path));
      } else if (entry is Directory && !skippedFolders.contains(name) && !_isPackage(entry)) {
        if (_holdsPackage(entry)) {
          _addTargets(folder: entry, root: root, globs: globs, targets: targets);
        } else if (_holdsDart(entry)) {
          targets.add(p.relative(entry.path, from: root.path));
        }
      }
    }
  }

  /// Whether [first] and [second] hold the same diagnostics, in any order.
  static bool isSame({required List<ReportedDiagnostic> first, required List<ReportedDiagnostic> second}) {
    if (first.length != second.length) return false;
    final firstKeys = first.map(_keyOf).toList()..sort();
    final secondKeys = second.map(_keyOf).toList()..sort();
    for (var index = 0; index < firstKeys.length; index++) {
      if (firstKeys[index] != secondKeys[index]) return false;
    }
    return true;
  }

  static String _keyOf(ReportedDiagnostic diagnostic) =>
      '${diagnostic.path}:${diagnostic.offset}:${diagnostic.length}:${diagnostic.code}';

  /// The diagnostics of each run of [runs], each the targets of one
  /// `dart analyze`, the whole package when empty.
  Future<List<ReportedDiagnostic>> _analyze(List<List<String>> runs) async => <ReportedDiagnostic>[
    for (final targets in runs) ...await _run(targets),
  ];

  /// Whether a folder below [root] is a package.
  static bool _isHoldingPackage(Directory root) => root
      .listSync(followLinks: false)
      .whereType<Directory>()
      .any((folder) => !p.basename(folder.path).startsWith('.') && (_isPackage(folder) || _holdsPackage(folder)));

  static bool _isPackage(Directory folder) => File(p.join(folder.path, 'pubspec.yaml')).existsSync();

  /// Whether a folder below [folder] is a package.
  static bool _holdsPackage(Directory folder) => folder
      .listSync(recursive: true, followLinks: false)
      .any((entry) => entry is File && p.basename(entry.path) == 'pubspec.yaml' && !_isHidden(entry.path, folder));

  /// Whether [folder] holds a Dart file, so that a folder of assets or of
  /// native code is not analyzed for nothing.
  static bool _holdsDart(Directory folder) => folder
      .listSync(recursive: true, followLinks: false)
      .any((entry) => entry is File && entry.path.endsWith('.dart') && !_isHidden(entry.path, folder));

  static bool _isHidden(String path, Directory folder) =>
      p.split(p.relative(path, from: folder.path)).any((part) => part.startsWith('.'));

  Future<List<ReportedDiagnostic>> _run(List<String> targets) async {
    final ProcessResult result;
    try {
      result = await Process.run(Platform.resolvedExecutable, <String>[
        'analyze',
        '--format=json',
        '--no-fatal-warnings',
        ...targets,
      ], workingDirectory: directory.path);
    } on ProcessException catch (error) {
      throw CommonLintsException(
        code: CommonLintsErrorCode.analysisFailed,
        message: 'dart analyze could not start in ${directory.path}.',
        cause: error,
      );
    }
    final json = reportOf(result.stdout as String);
    if (json == null) {
      throw CommonLintsException(
        code: CommonLintsErrorCode.analysisFailed,
        message:
            'dart analyze gave no report in ${directory.path}: '
            '${(result.stderr as String).trim()}',
      );
    }
    final Object? report;
    try {
      report = jsonDecode(json);
    } on FormatException catch (error) {
      throw CommonLintsException(
        code: CommonLintsErrorCode.analysisFailed,
        message: 'The report of dart analyze could not be read.',
        cause: error,
      );
    }
    if (report case {'diagnostics': final List<Object?> entries}) {
      return <ReportedDiagnostic>[for (final entry in entries) ?ReportedDiagnostic.fromJson(entry)];
    }
    return const <ReportedDiagnostic>[];
  }

  /// The JSON report in [output], what `dart analyze --format=json` prints:
  /// from its line that starts with `{"version"`, or else its first line
  /// that starts with `{`, so that a warning printed before the report,
  /// even one holding a brace, is skipped. `null` when there is none.
  static String? reportOf(String output) {
    final version = RegExp(r'^\{"version"', multiLine: true).firstMatch(output);
    final start = version?.start ?? RegExp(r'^\{', multiLine: true).firstMatch(output)?.start;
    return start == null ? null : output.substring(start);
  }
}
