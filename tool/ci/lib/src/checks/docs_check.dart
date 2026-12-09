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

import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/docs/docs_build.dart';
import 'package:caleb_ci/src/docs/docs_site.dart';
import 'package:caleb_ci/src/repository.dart';

/// Checks that `docs.json` and `docs/` hold exactly what
/// `tool/ci/bin/generate_docs.dart` writes from the READMEs and the guides.
///
/// docs.page publishes the committed files, so a guide changed without
/// running the generator would leave the site on its old text. A file of
/// `docs/` that no page writes is a finding too, since it would be published
/// without a source, and so is every link of a source that leads nowhere.
final class DocsCheck implements RepositoryCheck {
  /// The site to generate.
  final DocsSite site;

  /// A check of the files of [site].
  const DocsCheck(this.site);

  /// The command that writes the files again.
  static const String command = 'dart run tool/ci/bin/generate_docs.dart';

  @override
  String get name => 'Docs site up to date';

  @override
  List<Finding> run(Repository repository) {
    final build = DocsBuild.of(site: site, repository: repository);
    return <Finding>[
      ...build.problems,
      for (final entry in build.files.entries)
        if (!repository.isFile(entry.key))
          Finding(path: entry.key, message: 'is missing: run `$command`.')
        else if (repository.read(entry.key) != entry.value)
          Finding(path: entry.key, message: 'is out of date: run `$command`.'),
      for (final path in repository.files())
        if (path.startsWith('${DocsSite.folder}/') && !build.files.containsKey(path))
          Finding(path: path, message: 'is not a page of the site: run `$command` to remove it.'),
    ];
  }
}
