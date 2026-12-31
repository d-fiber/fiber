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

/// What fiber_backend and fiber_backend_services share on top of the engine:
/// the types of a request and of its answer, the environment, the journal,
/// the trace and the metrics of the process, the client of Valkey, the rate
/// limits and the realtime families.
///
/// A project never imports it: `package:fiber_backend/server.dart` and
/// `package:fiber_backend_services/fiber_backend_services.dart` re-export
/// what a route and a service may read of it.
///
/// ```dart
/// import 'package:fiber_backend_engine/fiber_backend_engine.dart';
///
/// const refusal = Refusal.notFound(message: 'No such invoice.');
/// ```
library;

export 'package:fiber_backend_engine/src/clients/valkey/connection/valkey_client.dart';
export 'package:fiber_backend_engine/src/clients/valkey/connection/valkey_url.dart';
export 'package:fiber_backend_engine/src/clients/valkey/pubsub/valkey_subscriber.dart';
export 'package:fiber_backend_engine/src/clients/valkey/valkey.dart';
export 'package:fiber_backend_engine/src/clients/valkey/valkey_exception.dart';
export 'package:fiber_backend_engine/src/diagnostics/logging/logger.dart';
export 'package:fiber_backend_engine/src/diagnostics/logging/redaction.dart';
export 'package:fiber_backend_engine/src/diagnostics/logging/trace_context.dart';
export 'package:fiber_backend_engine/src/diagnostics/metrics/metrics.dart';
export 'package:fiber_backend_engine/src/environment/environment.dart';
export 'package:fiber_backend_engine/src/environment/kit_address.dart';
export 'package:fiber_backend_engine/src/environment/policy.dart';
export 'package:fiber_backend_engine/src/environment/sealed_environment.dart';
export 'package:fiber_backend_engine/src/rate_limit/drivers/counted.dart';
export 'package:fiber_backend_engine/src/rate_limit/drivers/local_rate_limiter.dart';
export 'package:fiber_backend_engine/src/rate_limit/drivers/memory_rate_limiter.dart';
export 'package:fiber_backend_engine/src/rate_limit/drivers/rate_limit_driver.dart';
export 'package:fiber_backend_engine/src/rate_limit/drivers/valkey_rate_limiter.dart';
export 'package:fiber_backend_engine/src/rate_limit/rate_bucket.dart';
export 'package:fiber_backend_engine/src/rate_limit/rate_decision.dart';
export 'package:fiber_backend_engine/src/rate_limit/rate_limit.dart';
export 'package:fiber_backend_engine/src/rate_limit/rate_limiter.dart';
export 'package:fiber_backend_engine/src/rate_limit/unproven_quota.dart';
export 'package:fiber_backend_engine/src/realtime/presence.dart';
export 'package:fiber_backend_engine/src/realtime/realtime_bus.dart';
export 'package:fiber_backend_engine/src/realtime/realtime_capability.dart';
export 'package:fiber_backend_engine/src/realtime/realtime_client.dart';
export 'package:fiber_backend_engine/src/realtime/realtime_event.dart';
export 'package:fiber_backend_engine/src/realtime/topic.dart';
export 'package:fiber_backend_engine/src/serving/resumable_uploads.dart';
export 'package:fiber_backend_engine/src/serving/server_services.dart';
export 'package:fiber_backend_engine/src/types/errors/programming_error.dart';
export 'package:fiber_backend_engine/src/types/errors/refusal.dart';
export 'package:fiber_backend_engine/src/types/models/gen_model.dart';
export 'package:fiber_backend_engine/src/types/models/json_model.dart';
export 'package:fiber_backend_engine/src/types/pagination/cursor_page.dart';
export 'package:fiber_backend_engine/src/types/pagination/page.dart';
export 'package:fiber_backend_engine/src/types/pagination/page_request.dart';
export 'package:fiber_backend_engine/src/types/pagination/query_number.dart';
export 'package:fiber_backend_engine/src/types/scope/caller.dart';
export 'package:fiber_backend_engine/src/types/scope/request_scope.dart';
export 'package:fiber_backend_engine/src/types/scope/system.dart';
export 'package:fiber_backend_engine/src/types/values/backoff.dart';
export 'package:fiber_backend_engine/src/types/values/clock.dart';
export 'package:fiber_backend_engine/src/types/values/identifier.dart';
export 'package:fiber_backend_engine/src/types/values/size.dart';
