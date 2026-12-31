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

/// Everything a test of the routes of a project needs: this library
/// re-exports `package:test` and the doubles of
/// `package:fiber_backend_engine/testing.dart`. The doubles of the services
/// come from `package:fiber_backend_services/testing.dart`, through the
/// services package of the project.
///
/// - `TestRequestContext` calls a route without a server and provides the
///   doubles of what it reads.
/// - `isOk`, `isNotFound`, `hasStatus` and their siblings match the status
///   of a `Result`; `expectBody` and `expectJsonBody` check a body;
///   `expectNotAllowedMethods` checks the methods a route refuses.
///
/// ```dart
/// import 'package:fiber_backend/testing.dart';
///
/// void main() {
///   test('the welcome route answers 200', () async {
///     final context = TestRequestContext(path: '/');
///     expect(await const Welcome().call(context.context), isOk);
///   });
/// }
/// ```
library;

export 'package:fiber_backend/src/testing/context_double.dart' show TestRequestContext;
export 'package:fiber_backend/src/testing/matchers/body.dart' show expectBody, expectJsonBody;
export 'package:fiber_backend/src/testing/matchers/methods.dart' show expectNotAllowedMethods;
export 'package:fiber_backend/src/testing/matchers/status.dart';
export 'package:fiber_backend_engine/testing.dart';
export 'package:test/test.dart';
