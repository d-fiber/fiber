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

/// The greetings the routes of this project answer, shared by them.
library;

import 'package:fiber_backend/server.dart';

/// The greeting a route answers when it names no one.
const defaultGreeting = 'Hello!';

/// Who a greeting is for, as a route reads it from its path.
final class Greeted {
  /// The name of the one greeted.
  final String name;

  /// Whether the name came from the path rather than the default.
  final bool isNamed;

  /// The one called [name], [isNamed] when the path gave the name.
  const Greeted({required this.name, required this.isNamed});
}

/// The one the path of [context] names, from its `name` parameter.
///
/// ```dart
/// final greeted = greetedIn(context); // Greeted(name: 'ada', isNamed: true)
/// ```
Greeted greetedIn(RequestContext context) => Greeted(name: context.param('name'), isNamed: true);
