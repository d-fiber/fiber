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
import 'package:fiber_lint/src/analysis/library/package_names.dart';

/// The packages inside Fiber, which a project reaches through its umbrella
/// packages only: every package fiber_app and fiber_app_services depend on,
/// directly or through each other, and the parts that pair with them. The
/// analyzer plugins of the umbrella packages, fiber_app_lints,
/// fiber_services_lints and fiber_web_app_lints, are among them: they build
/// on fiber_lint, and a project turns them on in its `analysis_options.yaml`.
const List<String> fiberInnerPackages = <String>[
  'fiber_analytika',
  'fiber_app_analytika',
  'fiber_app_blackbox',
  'fiber_app_chrono',
  'fiber_app_lints',
  'fiber_app_network_media',
  'fiber_blackbox',
  'fiber_chrono',
  'fiber_core_services',
  'fiber_database',
  'fiber_database_devtools',
  'fiber_env',
  'fiber_json',
  'fiber_lint',
  'fiber_log',
  'fiber_network_media',
  'fiber_observable',
  'fiber_parity',
  'fiber_services_analytika',
  'fiber_services_blackbox',
  'fiber_services_chrono',
  'fiber_services_lints',
  'fiber_services_network_media',
  'fiber_web_app_lints',
];

/// The packages a project may import directly: the umbrella packages,
/// fiber_app and fiber_app_services, fiber_services before its rename, and
/// their web kits fiber_web_app and fiber_web_services, which bring the
/// packages of [fiberInnerPackages], set them up and export what a project
/// may use of them, and fiber_app_spec, the spec that fiber_app, Forge and
/// the command line share. Their own files, and those of their `example/`
/// package, import the inner packages.
const List<String> fiberUmbrellaPackages = <String>[
  'fiber_app',
  'fiber_app_services',
  'fiber_app_spec',
  'fiber_services',
  'fiber_web_app',
  'fiber_web_services',
];

/// The package of `Observable` and `Initializable`.
const String observablePackage = 'fiber_observable';

/// The packages inside Fiber that the umbrella packages the file checked
/// in [context] may import export, through their own files too, as
/// `export 'package:fiber_parity/fiber_parity.dart';` in
/// `package:fiber_app/fiber_app.dart` or in a file it exports. The
/// umbrella packages are those of [dependenciesSeenBy]: a file of `lib`
/// does not see the `dev_dependencies`.
///
/// ```dart
/// if (exportedByUmbrellas(context).contains('fiber_observable')) { ... }
/// ```
List<String> exportedByUmbrellas(RuleContext context) {
  final file = context.currentUnit?.file;
  final converter = context.libraryElement?.session.uriConverter;
  if (file == null || converter == null) return const <String>[];
  final exported = <String>[];
  for (final umbrella in dependenciesSeenBy(file).where(fiberUmbrellaPackages.contains)) {
    final path = converter.uriToPath(Uri.parse('package:$umbrella/$umbrella.dart'));
    if (path == null) continue;
    _addExports(file: file.provider.getFile(path), umbrella: umbrella, exported: exported, read: <String>[]);
  }
  return exported;
}

/// Adds to [exported] the packages that [file], a library of [umbrella],
/// exports, following its exports of other files of [umbrella]. [read]
/// holds the paths already read.
void _addExports({
  required File file,
  required String umbrella,
  required List<String> exported,
  required List<String> read,
}) {
  if (read.contains(file.path) || !file.exists) return;
  read.add(file.path);
  final String content;
  try {
    content = file.readAsStringSync();
  } on FileSystemException {
    return;
  }
  final unit = parseString(content: content, throwIfDiagnostics: false).unit;
  for (final directive in unit.directives.whereType<ExportDirective>()) {
    for (final uri in <String?>[
      directive.uri.stringValue,
      for (final configuration in directive.configurations) configuration.uri.stringValue,
    ]) {
      if (uri == null) continue;
      final ownPrefix = 'package:$umbrella/';
      if (uri.startsWith(ownPrefix)) {
        final library = file.provider.pathContext.join(_libFolderOf(file), uri.substring(ownPrefix.length));
        _addExports(file: file.provider.getFile(library), umbrella: umbrella, exported: exported, read: read);
      } else if (uri.startsWith('package:')) {
        final name = uri.substring('package:'.length).split('/').first;
        if (!exported.contains(name)) exported.add(name);
      } else if (!uri.contains(':')) {
        final library = file.provider.pathContext.normalize(file.provider.pathContext.join(file.parent.path, uri));
        _addExports(file: file.provider.getFile(library), umbrella: umbrella, exported: exported, read: read);
      }
    }
  }
}

/// The `lib` folder that holds [file].
String _libFolderOf(File file) {
  var folder = file.parent;
  while (folder.shortName != 'lib' && !folder.isRoot) {
    folder = folder.parent;
  }
  return folder.path;
}
