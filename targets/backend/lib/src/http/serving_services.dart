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

import 'package:fiber_backend_engine/fiber_backend_engine.dart';
import 'package:meta/meta.dart';

/// The services the server of this isolate started, which the routes, the
/// authentication of the accounts and the shutdown read.
///
/// fiber_backend does not depend on fiber_backend_services: the server
/// reads the `services` of its `ScribeServer` once, as it starts them, and keeps them
/// here, so that a route `Upload` or the middleware of the accounts finds
/// them without being handed the server.
///
/// ```dart
/// ServingServices.current = server.services;
/// await ServingServices.current.start(isolates);
/// ```
@internal
abstract final class ServingServices {
  /// The services of this isolate, null before the server starts them.
  static ServerServices? _current;

  /// The services the server of this isolate started.
  ///
  /// Throws a [StateError] before the server starts them.
  static ServerServices get current =>
      _current ?? (throw StateError('No server started its services in this isolate.'));

  /// Keeps [services] as those of this isolate.
  static set current(ServerServices services) => _current = services;

  /// Whether the server of this isolate started services.
  static bool get isServing => _current != null;

  /// Forgets the services of this isolate, once they stopped.
  static void forget() => _current = null;
}
