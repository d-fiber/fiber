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

import 'package:caleb_ci/src/checks/docs_check.dart';
import 'package:caleb_ci/src/docs/docs_build.dart';
import 'package:test/test.dart';

import '../support/fixture_repository.dart';
import '../support/sample_site.dart';

void main() {
  const check = DocsCheck(sampleSite);

  /// A repository holding the sources of the sample site and the files the
  /// generator writes from them.
  FixtureRepository generated() {
    final fixture = FixtureRepository.create(sampleSiteFiles);
    fixture.write(DocsBuild.of(site: sampleSite, repository: fixture.repository).files);
    return fixture;
  }

  List<String> messages(FixtureRepository fixture) =>
      check.run(fixture.repository).map((finding) => finding.toString()).toList();

  test('the generated files pass', () {
    // Arrange
    final fixture = generated();

    // Act
    final found = messages(fixture);

    // Assert
    expect(found, isEmpty);
  });

  test('a source changed without generating again is found', () {
    // Arrange
    final fixture = generated()..write(<String, String>{'app/doc/provider.md': '# provider\n\nNew text.\n'});

    // Act
    final found = messages(fixture);

    // Assert
    expect(found, <String>['docs/app/provider.mdx: is out of date: run `${DocsCheck.command}`.']);
  });

  test('a page never generated is found', () {
    // Arrange
    final fixture = FixtureRepository.create(sampleSiteFiles);

    // Act
    final found = messages(fixture);

    // Assert
    expect(found, hasLength(6));
    expect(found.first, 'docs.json: is missing: run `${DocsCheck.command}`.');
  });

  test('a file of docs/ that no page writes is found', () {
    // Arrange
    final fixture = generated()..write(<String, String>{'docs/old.mdx': '# old\n'});

    // Act
    final found = messages(fixture);

    // Assert
    expect(found, <String>['docs/old.mdx: is not a page of the site: run `${DocsCheck.command}` to remove it.']);
  });

  test('a link of a source that leads nowhere is found', () {
    // Arrange
    final fixture = generated()..write(<String, String>{'cli/README.md': '# cli\n\n[x](missing.md)\n'});

    // Act
    final found = messages(fixture);

    // Assert
    expect(found, <String>[
      'cli/README.md:3: links to missing.md, which is neither a page nor a repository file.',
      'docs/tools/cli.mdx: is out of date: run `${DocsCheck.command}`.',
    ]);
  });
}
