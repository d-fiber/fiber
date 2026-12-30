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

import 'package:fiber_core_services/src/scope/lifecycle_callbacks.dart';

/// What a package that builds services adds around the start and the
/// disposal of a `ServiceScope`, such as holding its events while the
/// services start.
///
/// The generated `Services` gives its scope the hooks of its package:
///
/// ```dart
/// static final ServiceScope _scope = ServiceScope(hooks: AppScopeHooks());
/// ```
///
/// The base class adds nothing.
base class ScopeHooks {
  /// Hooks that add nothing.
  const ScopeHooks();

  /// Runs [create], which creates the services. An override runs it inside
  /// what it needs, and completes once it completed.
  Future<void> create(CreateServices create) => create();

  /// Ends what [create] started, once the services are disposed of, or once
  /// a start failed.
  Future<void> dispose() async {}
}
