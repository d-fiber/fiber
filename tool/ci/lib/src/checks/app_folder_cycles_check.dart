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

import 'package:caleb_ci/src/checks/folder_cycles_check.dart';

/// Checks that no folder of `targets/app/lib/src` reaches itself again through
/// its imports, such as `app/theme/fonts/` importing `app/theme/` which
/// imports `app/theme/fonts/`.
///
/// It keeps every folder of `fiber_app` readable and testable on its own,
/// on top of the folders it imports.
///
/// ```dart
/// const check = AppFolderCyclesCheck();
/// check.run(repository); // empty while the folders import one way only
/// ```
final class AppFolderCyclesCheck extends FolderCyclesCheck {
  /// The app folder cycles check.
  const AppFolderCyclesCheck();

  @override
  String get name => 'fiber_app has no folder cycle in lib/src';

  @override
  String get package => 'fiber_app';

  @override
  String get sources => 'targets/app/lib/src';
}
