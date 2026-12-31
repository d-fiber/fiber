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

import 'package:fiber_backend_engine/src/serving/resumable_uploads.dart';
import 'package:fiber_backend_engine/src/types/scope/caller.dart';

/// What the server of a scribe project needs of its services: their start
/// and their stop, the crons stopped before the server drains, the callers
/// proven by an access token, and the uploads sent in parts.
///
/// fiber_backend serves the routes, fiber_backend_services runs the
/// services, and neither depends on the other: the server asks this
/// interface, fiber_backend_services implements it, and the code
/// `scribe generate` writes for a project hands the implementation to the
/// server. A test of the server hands it a fake.
///
/// ```dart
/// final class NoServices implements ServerServices {
///   const NoServices();
///
///   @override
///   Future<void> start(int isolates) async {}
///
///   @override
///   Future<void> quiesce() async {}
///
///   @override
///   Future<void> stop() async {}
///
///   @override
///   bool get isAuthInitialized => false;
///
///   @override
///   Future<AuthenticatedCaller?> callerOf(String token) async => null;
///
///   @override
///   ResumableUploads get uploads => throw StateError('No bucket.');
/// }
/// ```
abstract interface class ServerServices {
  /// Initializes the capabilities and starts the services, once in each
  /// isolate of a server of [isolates] isolates, before the server listens.
  Future<void> start(int isolates);

  /// Stops what starts work on its own, the loop of the crons, as the
  /// server begins to drain, and completes once the tries under way ended.
  ///
  /// The queues keep running until [stop], since a request in flight or a
  /// cron may still push a job.
  Future<void> quiesce();

  /// Releases the services, then the capabilities, in the reverse order
  /// they started, once the server stopped serving.
  Future<void> stop();

  /// Whether the accounts are initialized, so that the server proves the
  /// caller of each request that carries an access token with [callerOf].
  bool get isAuthInitialized;

  /// The caller the access [token] proves, or null when no session of an
  /// account issued it, it expired, or its account is banned.
  Future<AuthenticatedCaller?> callerOf(String token);

  /// The uploads a route `Upload` receives in parts.
  ///
  /// Throws a [StateError] when the bucket of the project keeps no resumable
  /// upload, or when no bucket is initialized.
  ResumableUploads get uploads;
}
