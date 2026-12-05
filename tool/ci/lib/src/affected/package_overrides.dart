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

/// The steps of a package that its pubspec cannot tell.
///
/// Most steps of a package job come from its pubspec and its folders. A few
/// packages need more: a test that only runs in a browser, a test that needs
/// the VM service, or an example whose analysis must report diagnostics on
/// purpose. They are listed in [packageOverrides].
final class PackageOverride {
  /// The arguments added to `flutter test`, such as `--enable-vmservice`.
  final String testArguments;

  /// The test file or folder also run in Chrome, compiled to JavaScript then
  /// to WebAssembly, or an empty string when the package has none.
  final String browserTests;

  /// The package whose DevTools extension this package is the app of,
  /// relative to this package, or an empty string.
  ///
  /// The app is built into `extension/devtools` of that package, then the
  /// extension is validated. The built folder is ignored by git, so the CI
  /// builds it before validating.
  final String devtoolsPackage;

  /// The diagnostic codes the analysis of the example must report.
  ///
  /// When it is not empty, the example shows diagnostics on purpose: its
  /// analysis may report warnings and infos but no error, and every code of
  /// this list must appear, which proves the analyzer plugin ran.
  final List<String> expectedExampleDiagnostics;

  /// The extra steps of one package.
  const PackageOverride({
    this.testArguments = '',
    this.browserTests = '',
    this.devtoolsPackage = '',
    this.expectedExampleDiagnostics = const <String>[],
  });
}

/// The packages that need more than their pubspec tells, by package name.
const Map<String, PackageOverride> packageOverrides = <String, PackageOverride>{
  'fiber_provider': PackageOverride(browserTests: 'test/src/system/web'),
  'fiber_provider_devtools': PackageOverride(
    testArguments: '--enable-vmservice',
    devtoolsPackage: '../../app/ui/provider',
  ),
  'fiber_database_devtools': PackageOverride(
    devtoolsPackage: '../../data/database',
  ),
  'fiber_app_lints': PackageOverride(
    expectedExampleDiagnostics: <String>[
      'prefer_provider_select',
      'select_builder_mismatch',
      'select_mutable_object',
      'stale_provider_read',
      'unguarded_notify',
      'unremoved_listener',
      'unstored_subscription',
      'untyped_provider_builder',
    ],
  ),
};
