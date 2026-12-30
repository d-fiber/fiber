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

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/file_system/file_system.dart';

/// The files of `lib/src/` that a generated file of `lib/gen/` imports.
///
/// A generator that wires the functions of a project into its generated
/// code imports their file: scribe_cli writes the handler of a cron, of a
/// queue or of a mail into `lib/gen/capabilities/`, which imports the file
/// of `lib/src/` that declares it.
///
/// ```dart
/// // lib/gen/capabilities/cron.dart
/// import 'package:todos/src/todos/purge_done.dart' as src_todos_purge_done_lib;
///
/// GeneratedImports.isImported(context: context, uri: Uri.parse('package:todos/src/todos/purge_done.dart')); // true
/// ```
abstract final class GeneratedImports {
  /// The folder of the generated files, from `lib/`.
  static const String folder = 'gen';

  /// Whether a generated file of the package [context] analyzes imports
  /// [uri], a file of its `lib/`.
  ///
  /// The generated files are read without being resolved, and a file that
  /// cannot be read imports nothing.
  static bool isImported({required RuleContext context, required Uri uri}) {
    final root = context.package?.root;
    if (root == null || !uri.isScheme('package')) return false;
    final generated = root.getFolder('lib').getFolder(folder);
    if (!generated.exists) return false;
    final base = Uri.parse('package:${uri.pathSegments.first}/$folder/');
    return _importsIn(folder: generated, base: base).contains(uri);
  }

  static Set<Uri> _importsIn({required Folder folder, required Uri base}) => <Uri>{
    for (final child in folder.getChildren())
      ...switch (child) {
        Folder() => _importsIn(folder: child, base: base.resolve('${child.shortName}/')),
        File(:final shortName) when shortName.endsWith('.dart') => _importsOf(file: child, base: base),
        _ => const <Uri>{},
      },
  };

  static Set<Uri> _importsOf({required File file, required Uri base}) {
    try {
      final unit = parseString(content: file.readAsStringSync(), throwIfDiagnostics: false).unit;
      return <Uri>{
        for (final directive in unit.directives)
          if (directive is ImportDirective) ?_uriOf(directive: directive, base: base),
      };
    } on FileSystemException {
      return const <Uri>{};
    }
  }

  static Uri? _uriOf({required ImportDirective directive, required Uri base}) {
    final text = directive.uri.stringValue;
    if (text == null) return null;
    final uri = Uri.tryParse(text);
    return uri == null ? null : base.resolveUri(uri);
  }
}
