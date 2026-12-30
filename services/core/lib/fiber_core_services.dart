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

/// The services of a Fiber program, shared by the app and the backend:
/// the `@Service` annotation, the `ServiceImpl` base of every service, and
/// the errors of their setup.
///
/// A program does not depend on this package directly: it comes with
/// `fiber_app_services` for a Flutter app, and with `fiber_backend_services`
/// for a server, which export it and generate the `Services` that creates
/// the services.
///
/// ```dart
/// @Service()
/// final class InvoiceServiceImpl extends ServiceImpl implements InvoiceService {
///   final PaymentService _payments;
///
///   InvoiceServiceImpl(this._payments);
/// }
/// ```
library;

export 'package:fiber_core_services/src/service/errors/service_setup_error.dart';
export 'package:fiber_core_services/src/service/service.dart';
export 'package:fiber_core_services/src/service/service_impl.dart'
    hide disposeService, initializeService, markServiceInitialized, releaseService;
export 'package:fiber_observable/fiber_observable.dart' show NotInitializedError, Observable;
