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

import 'package:caleb_ci/src/release/release_tag.dart';

/// The dependency an app writes in its pubspec to use a released package
/// through git.
final class GitDependency {
  /// The name of the package.
  final String name;

  /// The directory of the package, relative to the repository root.
  final String directory;

  /// The release tag.
  final ReleaseTag tag;

  /// The url of the git repository, or null when it is unknown: the lines
  /// then hold a placeholder.
  final String? url;

  /// The dependency on the package [name] in [directory] of the repository
  /// at [url], at [tag].
  const GitDependency({
    required this.name,
    required this.directory,
    required this.tag,
    this.url,
  });

  /// The lines of the dependency in a pubspec, indented by [indent].
  List<String> lines([String indent = '']) => <String>[
    '$indent$name:',
    '$indent  git:',
    '$indent    url: ${url ?? '<url of this repository>'}',
    '$indent    path: $directory',
    '$indent    ref: ${tag.name}',
  ];
}
