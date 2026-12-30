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

import 'package:fiber_app_services/fiber_app_services.dart';

import 'remote_rejection.dart';

part '../../gen/json/models/cloud/remote_answer.g.dart';

@JsonUnion(key: 'status', fallback: RemoteUnknown)
sealed class RemoteAnswer {
  const RemoteAnswer();

  factory RemoteAnswer.fromJson(Object? json) => _$RemoteAnswerFromJson(json);

  Map<String, Object?> toJson() => _$RemoteAnswerToJson(this);
}

@Json(rename: JsonRename.snake)
@JsonTag('accepted')
final class RemoteAccepted extends RemoteAnswer {
  final int revision;

  const RemoteAccepted(this.revision);
}

@Json(rename: JsonRename.snake)
@JsonTag('retry_later')
final class RemoteRetryLater extends RemoteAnswer {
  final int retryAfterSeconds;

  const RemoteRetryLater(this.retryAfterSeconds);
}

@Json(rename: JsonRename.snake)
@JsonTag('rejected')
final class RemoteRejected extends RemoteAnswer {
  final RemoteRejection reason;

  const RemoteRejected(this.reason);
}

@Json()
final class RemoteUnknown extends RemoteAnswer {
  final String status;

  const RemoteUnknown(this.status);
}
