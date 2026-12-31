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

/// The vocabulary every family of scribe shares: the refusals and the
/// programming errors, the values (`Clock`, `Identifier`, `Size`), the
/// pagination, the caller of a request (`Caller`, `RequestScope`, `System`),
/// and the models that travel as JSON (`JsonModel`, `Models`, `GenModel`).
///
/// It depends on no other family, so the others build on it.
///
/// ```dart
/// import 'package:fiber_backend_services/types.dart';
///
/// const refusal = Refusal.missing('No todo numbered 7.');
/// final id = Identifier.next();
/// ```
library;

export 'package:fiber_backend_engine/fiber_backend_engine.dart'
    show
        AnonymousCaller,
        AuthenticatedCaller,
        Caller,
        Clock,
        ConfigurationError,
        CursorPage,
        CursorRequest,
        DuplicateDeclarationError,
        GenModel,
        Identifier,
        JsonModel,
        Models,
        Page,
        PageRequest,
        ProgrammingError,
        Refusal,
        RefusalKind,
        RequestScope,
        ServiceCaller,
        Size,
        System,
        TimeSource,
        UnregisteredModelError,
        WebhookCaller;
