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

/// The tables a scribe server registers as it initializes each capability,
/// and the migrations of the project.
///
/// The engine decides the order (`capabilityTables`), and the start of the
/// capabilities registers each owner in that order through
/// [registerCapabilityTables]. The tables of scribe are no migration:
/// `DatabaseCapability.migrate` creates them first, at each start, so a
/// migration of the project, under `app`, may reference `__accounts__`.
library;

import 'package:fiber_backend_engine/kit.dart' show SetupTables;
import 'package:fiber_backend_services/src/auth/auth_capability.dart';
import 'package:fiber_backend_services/src/bucket/bucket_capability.dart';
import 'package:fiber_backend_services/src/cron/cron_capability.dart';
import 'package:fiber_backend_services/src/queue/queue_capability.dart';
import 'package:fiber_backend_services/src/smtp/smtp_capability.dart';
import 'package:meta/meta.dart';

/// Registers [tables], those of a capability, or the migrations of the
/// project through [app].
///
/// ```dart
/// registerCapabilityTables(tables: SetupTables.cron);
/// ```
@internal
void registerCapabilityTables({required SetupTables tables, void Function()? app}) => switch (tables) {
  SetupTables.mail => SmtpCapability.registerTables(),
  SetupTables.bucket => BucketCapability.registerTables(),
  SetupTables.auth => AuthCapability.registerTables(),
  SetupTables.app => app?.call(),
  SetupTables.queue => QueueCapability.registerTables(),
  SetupTables.cron => CronCapability.registerTables(),
};
