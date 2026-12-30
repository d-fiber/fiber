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

/// What the server of fiber_backend reads of the engine, and nothing a
/// project imports: the server of the engine, its requests, its sockets and
/// its routes, and the parsers of the settings a deployment checks before it
/// starts.
///
/// The engine lives here, beside the capabilities that call it, so the
/// server reaches it through this library rather than through `src/`. A
/// project imports `fiber_backend_services.dart`, whose names it may rely
/// on; these may change in any release.
library;

export 'package:fiber_backend_services/src/database/connection/database_url.dart' show DatabaseUrl;
export 'package:fiber_backend_services/src/database/protection/encryption/column_keys.dart' show ColumnKeys;
export 'package:fiber_backend_services/src/database/protection/encryption/search_key.dart' show SearchKey;
export 'package:fiber_backend_services/src/engine/engine.dart';
export 'package:fiber_backend_services/src/engine/kit.dart'
    show
        AccessEntry,
        AuthCounting,
        AuthGate,
        AuthGateAdmit,
        AuthGateAnswer,
        AuthGateApplies,
        AuthGateFind,
        AuthGatePass,
        AuthGateRead,
        AuthGateRefusal,
        AuthGateRefuse,
        AuthGateScreen,
        AuthGateSettle,
        AuthGateSkip,
        AwsKeys,
        AwsRequestSigner,
        FormEvent,
        FormField,
        FormFileBytes,
        FormFileEnd,
        FormFileStart,
        FormRefusal,
        FormRefused,
        FramedPresence,
        MultipartForm,
        MultipartParser,
        MultipartWithoutBoundary,
        NotAForm,
        ReadUrlEncoded,
        RefusedUrlEncoded,
        TraceSpan,
        UrlEncodedForm,
        UrlEncodedRefusal,
        accessEntry,
        conditionalRead,
        errorFrame,
        formEncoding,
        gapFrame,
        isCrossSite,
        notModifiedHeaders,
        presenceJoinFrame,
        presenceLeaveFrame,
        presenceStateFrame,
        readBasicCredentials,
        readBearerToken,
        readCookies,
        readSince,
        readTrackFrame,
        readUrlEncoded,
        refusalAnswer,
        replyFrame,
        sha256Hex,
        startFrame,
        uploadChunkBytes,
        uploadMaxFileBytes,
        verifyHmacWebhook,
        verifyStandardWebhook;
export 'package:fiber_backend_services/src/engine/services.dart'
    show
        AdmissionOutcome,
        AdmissionPass,
        AdmissionRefused,
        AdmissionRethrow,
        AdmissionStage,
        AdmissionUnauthenticated,
        AdmissionVerify,
        AdmittedCaller,
        IdempotencyConflict,
        IdempotencyInvalid,
        IdempotencyKeyed,
        IdempotencyKeys,
        IdempotencyReplayed,
        IdempotencyRun,
        IdempotencyUnkeyed,
        UnprovenQuotaStep,
        WebhookDeliveries,
        WebhookDeliveryClaim,
        admit,
        unprovenQuota;
export 'package:fiber_backend_services/src/sms/transport/sms_url.dart' show SmsUrl;
