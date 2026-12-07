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

/// The services of the example app, and what the app reads from them.
///
/// The app imports this library next to `package:fiber_app/fiber_app.dart`:
/// it gives `FiberServices`, which `main` awaits first, `Services`, whose
/// getters the view models read, and the interfaces and models those
/// getters return. The implementations, the preferences and the database
/// module stay inside this package.
///
/// ```dart
/// Future<void> main() async {
///   await FiberServices.initialize();
///   await runApp(app());
/// }
/// ```
library;

export 'package:services/gen/services.g.dart';
export 'package:services/src/cloud/sync_result.dart';
export 'package:services/src/cloud/sync_service.dart';
export 'package:services/src/cloud/sync_skip_reason.dart';
export 'package:services/src/privacy/consent_service.dart';
export 'package:services/src/tasks/cost.dart';
export 'package:services/src/tasks/task.dart';
export 'package:services/src/tasks/task_id.dart';
export 'package:services/src/tasks/task_service.dart';
export 'package:services/src/tasks/task_title_empty_error.dart';
