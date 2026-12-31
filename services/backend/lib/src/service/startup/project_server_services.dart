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
import 'package:fiber_backend_services/src/auth/auth_capability.dart';
import 'package:fiber_backend_services/src/bucket/uploads/pending_uploads.dart';
import 'package:fiber_backend_services/src/cron/cron_capability.dart';
import 'package:fiber_backend_services/src/service/startup/capabilities/project_capabilities.dart';
import 'package:fiber_backend_services/src/service/startup/services_startup.dart';

/// The services of a project as the server of fiber_backend asks for them:
/// the generated `Services` starts them, and the capabilities answer the
/// rest.
///
/// `scribe generate` writes one in the `Services` of the project, which the
/// generated server hands to fiber_backend, so that neither package depends
/// on the other. [start] starts the services in each isolate, [quiesce]
/// stops the loop of the crons as the server drains, [stop] releases the
/// services and disposes of the capabilities, [callerOf] proves an access
/// token with the accounts, and [uploads] keeps the parts of the uploads in
/// the bucket.
///
/// ```dart
/// static const ServerServices server = ProjectServerServices(_startServer);
///
/// static Future<void> _startServer(int isolates) => initialize(isolates: isolates);
/// ```
final class ProjectServerServices implements ServerServices {
  /// The services of a project that declares none: the capabilities the
  /// environment configures, Valkey and Postgres, and no service.
  static const ProjectServerServices withoutServices = ProjectServerServices(_startWithoutServices);

  /// What starts the services in each isolate.
  final Future<void> Function(int isolates) _start;

  /// The services [_start] starts in each isolate, such as through the
  /// generated `Services.initialize`.
  const ProjectServerServices(this._start);

  @override
  Future<void> start(int isolates) => _start(isolates);

  @override
  Future<void> quiesce() => CronCapability.dispose();

  @override
  Future<void> stop() => ServicesStartup.disposeCurrent();

  @override
  bool get isAuthInitialized => AuthCapability.isInitialized.value;

  @override
  Future<AuthenticatedCaller?> callerOf(String token) => AuthCapability.callerOf(token);

  /// The uploads of the store `BucketCapability` opened.
  ///
  /// Throws a [StateError] when that store keeps no resumable upload, and a
  /// `NotInitializedError` before the bucket is initialized.
  @override
  ResumableUploads get uploads => PendingUploads.current;

  /// Initializes the capabilities of a project that declares none, for a
  /// process of [isolates] isolates, and creates no service.
  static Future<void> _startWithoutServices(int isolates) => ServicesStartup.initialize(
    createServices: _nothing,
    disposeServices: _nothing,
    capabilities: const ProjectCapabilities(),
    isolates: isolates,
  );

  /// Creates or releases nothing, for a project without services.
  static Future<void> _nothing() async {}
}
