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

import 'package:caleb_ci/src/docs/docs_build.dart';
import 'package:caleb_ci/src/docs/docs_site.dart';
import 'package:caleb_ci/src/docs/fiber_docs.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:path/path.dart' as p;

/// Writes `docs.json` and `docs/`, the docs.page site of Fiber, from the
/// READMEs and the guides listed in `lib/src/docs/fiber_docs.dart`, and
/// removes the pages that are no longer listed.
///
/// Run it after changing a README or a guide; `check_docs.dart` fails until
/// then. Exits with 1, writing nothing, when a source is missing or links to
/// nothing.
///
/// ```sh
/// dart run tool/ci/bin/generate_docs.dart
/// ```
void main() {
  final repository = Repository.locate();
  final build = DocsBuild.of(site: fiberDocs, repository: repository);
  if (build.problems.isNotEmpty) {
    build.problems.forEach(stderr.writeln);
    exitCode = 1;
    return;
  }
  final folder = Directory(repository.absolute(DocsSite.folder));
  if (folder.existsSync()) {
    for (final file in folder.listSync(recursive: true).whereType<File>()) {
      final path = p.posix.joinAll(p.split(p.relative(file.path, from: repository.root)));
      if (!build.files.containsKey(path)) file.deleteSync();
    }
  }
  for (final entry in build.files.entries) {
    File(repository.absolute(entry.key))
      ..createSync(recursive: true)
      ..writeAsStringSync(entry.value);
  }
  stdout.writeln('Wrote ${build.files.length} files of the docs site.');
}
