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

/// What the generated `Services` is made of: a `ServiceScope`, one
/// `ServiceSlot` per service, and the callbacks between them.
///
/// Only generated code and the packages that generate it import this
/// library, never the services themselves:
///
/// ```dart
/// import 'package:fiber_core_services/generated.dart' show ServiceScope, ServiceSlot;
///
/// abstract final class Services {
///   static final ServiceScope _scope = ServiceScope();
///   static final ServiceSlot<InvoiceService> _invoice = _scope.slot();
/// }
/// ```
library;

export 'package:fiber_core_services/src/scope/lifecycle_callbacks.dart';
export 'package:fiber_core_services/src/scope/release.dart';
export 'package:fiber_core_services/src/scope/scope_hooks.dart';
export 'package:fiber_core_services/src/scope/service_scope.dart';
export 'package:fiber_core_services/src/scope/service_slot.dart' hide ServiceHeld;
