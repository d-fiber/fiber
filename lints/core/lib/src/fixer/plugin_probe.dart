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

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fiber_lint/src/error/common_lints_error_code.dart';
import 'package:fiber_lint/src/error/common_lints_exception.dart';
import 'package:fiber_lint/src/fixer/analysis_run.dart';
import 'package:fiber_lint/src/fixer/package_options.dart';
import 'package:path/path.dart' as p;

/// Makes sure the analyzer plugins of a package run, so that the check and
/// the fix never trust an analysis that holds none of their diagnostics.
///
/// The analyzer builds one package for all the plugins of a context root.
/// When the plugins do not agree on a dependency, as two plugins built on
/// two majors of fiber_lint, that package does not resolve, no plugin runs,
/// and `dart analyze` says nothing about it: the package looks clean.
///
/// The probe starts an analysis server on the package and gives it a file
/// that breaks a rule, as an overlay: the file lives in the memory of the
/// server only, so nothing is written, and nothing is left behind when the
/// probe is stopped. The plugins run when a diagnostic of one of [codes]
/// comes back for that file within [timeout]. They do not when the server
/// reports that a plugin failed, or, from Dart 3.15, that it did not trust
/// them: the user trusts the plugins of a package with
/// `dart analyze --trust-plugins`, which the probe never does on its own.
///
/// ```dart
/// await PluginProbe(package: directory, codes: <String>['no_records']).run();
/// ```
final class PluginProbe {
  /// How long the probe waits for a diagnostic of the plugins.
  static const Duration defaultTimeout = Duration(minutes: 2);

  /// How long the server has to stop once the probe is done.
  static const Duration _shutdownTimeout = Duration(seconds: 10);

  /// The code of the file given to the server: a record and the word
  /// `watch`, which `no_records` and `no_watch_word` report.
  static const String probeCode = '(int, int) fiberLintProbe() => (1, 2);\n\nvoid watchFiberLintProbe() {}\n';

  /// What the analysis server says, from Dart 3.15, of plugins it does not
  /// run because the user has not trusted them.
  static const String untrustedMark = 'because they are not trusted';

  /// The start of the reason of a failure on plugins not trusted.
  static const String untrustedFailure = 'The analyzer did not trust them:';

  /// The package probed.
  final Directory package;

  /// The rules whose diagnostics say the plugins run.
  final List<String> codes;

  /// How long the probe waits for a diagnostic of [codes].
  final Duration timeout;

  /// The probe of the plugins of [package], waiting [timeout] for one of
  /// [codes].
  const PluginProbe({required this.package, required this.codes, this.timeout = defaultTimeout});

  /// Probes the package in [root] and each package it holds, as its
  /// `example/`, whose analysis options turn on a plugin.
  ///
  /// Throws a [CommonLintsException] of [CommonLintsErrorCode.pluginsNotStarted]
  /// for the first package whose plugins do not run.
  static Future<void> probeAll({required Directory root, required List<String> codes}) async {
    for (final package in <Directory>[root, ..._heldBy(root)]) {
      if (isPluginOn(package)) await PluginProbe(package: package, codes: codes).run();
    }
  }

  static List<Directory> _heldBy(Directory root) => <Directory>[
    for (final package in AnalysisRun.nestedPackagesOf(root)) ...<Directory>[package, ..._heldBy(package)],
  ];

  /// The path of the file the probe gives the server, one that does not
  /// exist: in `lib`, or at the root of a package without one.
  String get probePath {
    final lib = Directory(p.join(package.absolute.path, 'lib'));
    final folder = lib.existsSync() ? lib.path : package.absolute.path;
    return p.normalize(p.join(folder, 'fiber_lint_probe_${pid}_${DateTime.now().microsecondsSinceEpoch}.dart'));
  }

  /// Waits for a diagnostic of the plugins on the probe file.
  ///
  /// Throws a [CommonLintsException] of [CommonLintsErrorCode.pluginsNotStarted]
  /// when the server reports that a plugin failed, or when no diagnostic of
  /// [codes] comes within [timeout].
  Future<void> run() async {
    final path = probePath;
    final Process server;
    try {
      server = await Process.start(Platform.resolvedExecutable, <String>['language-server', '--protocol=analyzer']);
    } on ProcessException catch (error) {
      throw CommonLintsException(
        code: CommonLintsErrorCode.analysisFailed,
        message: 'The analysis server could not start in ${package.path}.',
        cause: error,
      );
    }
    final outcome = Completer<String?>();
    final lines = server.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) => _read(line: line, path: path, outcome: outcome));
    final errors = server.stderr.drain<void>();
    var id = 0;
    void send(String method, Map<String, Object?> params) =>
        server.stdin.writeln(jsonEncode(<String, Object?>{'id': '${id++}', 'method': method, 'params': params}));
    String? failure;
    try {
      // Any `lsp.handle` request turns on the LSP notifications, through
      // which the server says, from Dart 3.15, that it did not trust the
      // plugins. This one is empty: the server only answers with an error.
      send('lsp.handle', const <String, Object?>{'lspMessage': <String, Object?>{}});
      send('analysis.setAnalysisRoots', <String, Object?>{
        'included': <String>[path],
        'excluded': const <String>[],
      });
      send('analysis.updateContent', <String, Object?>{
        'files': <String, Object?>{
          path: <String, Object?>{'type': 'add', 'content': probeCode},
        },
      });
      send('analysis.setPriorityFiles', <String, Object?>{
        'files': <String>[path],
      });
      failure = await outcome.future.timeout(
        timeout,
        onTimeout: () => 'No diagnostic of the plugins came within ${timeout.inSeconds} s.',
      );
    } finally {
      send('analysis.updateContent', <String, Object?>{
        'files': <String, Object?>{
          path: <String, Object?>{'type': 'remove'},
        },
      });
      send('server.shutdown', const <String, Object?>{});
      await server.exitCode.timeout(_shutdownTimeout, onTimeout: () => _kill(server));
      await lines.cancel();
      await errors;
    }
    if (failure == null) return;
    final hint = failure.startsWith(untrustedFailure)
        ? 'trust them with `dart analyze --trust-plugins`, then run it again.'
        : 'their fiber_lint constraints disagree? List one plugin only, or plugins built on the same fiber_lint.';
    throw CommonLintsException(
      code: CommonLintsErrorCode.pluginsNotStarted,
      message: 'The analyzer plugins did not start in ${package.path} (context root ${package.path}): $hint $failure',
    );
  }

  /// Completes [outcome] from [line], a message of the server: with `null`
  /// on a diagnostic of [codes] for [path], with the reason on a failure of
  /// a plugin.
  void _read({required String line, required String path, required Completer<String?> outcome}) {
    if (outcome.isCompleted) return;
    final Object? json;
    try {
      json = jsonDecode(line);
    } on FormatException {
      return;
    }
    if (json case {'event': 'server.pluginError', 'params': {'message': final String message}}) {
      outcome.complete(message.split(RegExp(r'\n#0 ')).first.trim());
    } else if (json
        case {'event': 'lsp.notification', 'params': {'lspNotification': {'params': {'message': final String message}}}}
        when message.contains(untrustedMark)) {
      outcome.complete('$untrustedFailure ${message.trim()}');
    } else if (json
        case {'event': 'analysis.errors', 'params': {'file': final String file, 'errors': final List<Object?> errors}}
        when file == path) {
      final isPluginSeen = errors.any((error) => error is Map && codes.contains(error['code']));
      if (isPluginSeen) outcome.complete();
    }
  }

  static int _kill(Process server) {
    server.kill();
    return -1;
  }
}
