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

import 'package:caleb_ci/src/repository.dart';

/// Whether the `analysis_options.yaml` of [directory] turns on an analyzer
/// plugin, with a `plugins:` block of its own or through the include of a
/// `lints.yaml` that holds one, such as `package:fiber_app/lints.yaml`.
///
/// `dart analyze` runs the plugins only when it is given the root of the
/// package, so such a package is analyzed whole.
///
/// ```dart
/// isPluginTurnedOn(repository: repository, directory: 'targets/app'); // true: plugins: fiber_lint
/// ```
bool isPluginTurnedOn({required Repository repository, required String directory}) {
  final options = '$directory/analysis_options.yaml';
  if (!repository.isFile(options)) return false;
  final content = repository.read(options);
  return content.contains('plugins:') || content.contains('/lints.yaml');
}
