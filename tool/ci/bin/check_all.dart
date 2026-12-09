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

import 'package:caleb_ci/src/checks/check_runner.dart';

/// Checks every rule of the repository: the Fiber header, no comment outside
/// Dart, no record, versions that match the changelogs, one version for
/// `fiber_app`, `fiber_services` and `fiber_cli`, the packages of
/// `packages/` declared only by `fiber_app` and `fiber_services`,
/// native code only in `fiber_services`, no `fiber_app`
/// on the services side, no package of services in core, data or shared,
/// the app and the services sides of `packages/shared` kept apart, no
/// `fiber_json` in the app, analyzer plugins without Flutter or build
/// hooks, the sources of `fiber_app` and `fiber_services` kept by
/// family, and the docs site generated from the READMEs and the guides.
///
/// Exits with 1 when one rule is broken, after printing every finding of
/// every rule.
///
/// ```sh
/// dart run bin/check_all.dart
/// ```
void main() {
  exitCode = runRules(RepositoryRule.values);
}
