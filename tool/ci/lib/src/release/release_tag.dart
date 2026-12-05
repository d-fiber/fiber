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

/// The git tag of a release of the repository, such as `v1.0.1`.
///
/// `fiber_app` and `fiber_services` share their inner packages through
/// relative path dependencies, so an app that depends on both through git
/// must take them from the same commit. The repository therefore has one tag
/// per version, for every released package: `ref: v1.0.1`.
extension type const ReleaseTag._(String name) {
  static final RegExp _pattern = RegExp(r'^v(\d+\.\d+\.\d+.*)$');

  /// The tag of [version].
  ReleaseTag.of(String version) : name = 'v$version';

  /// The tag named [name], or null when [name] is not `v<version>`.
  static ReleaseTag? parse(String name) =>
      _pattern.hasMatch(name) ? ReleaseTag._(name) : null;

  /// The version the tag names, such as `1.0.1`.
  String get version => name.substring(1);
}
