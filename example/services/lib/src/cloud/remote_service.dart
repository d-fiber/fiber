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

import 'dart:convert';

import 'package:fiber_app_services/fiber_app_services.dart';

import '../../models/cloud/remote_answer.dart';
import '../../models/cloud/remote_rejection.dart';
import '../../models/config/configuration.dart';
import '../../models/tasks/task_snapshot.dart';

part '../../gen/log/cloud/remote_service.g.dart';

const Duration _latency = Duration(milliseconds: Configuration.remoteLatencyMs);
const int _busyRetrySeconds = 5;
const int _titleLimit = 80;

@Log(tag: 'remote')
abstract final class RemoteLogs {
  @TraceLog('Request {number} sent to {url}.')
  void sent({required int number, required String url});

  @DebugLog('Request answered {status}.')
  void answered({required String status});
}

/// The server of the example, simulated on the device so that the app runs without a backend: it answers after
/// `REMOTE_LATENCY_MS` of the `.env`, asks to retry later every `REMOTE_BUSY_EVERY` requests, and refuses a title
/// longer than 80 characters.
abstract interface class RemoteService {
  /// Registers the device, and gives the token its next requests carry.
  Future<String> register();

  /// Sends [task] with [token], once for every [idempotencyKey], and gives the answer of the server.
  Future<RemoteAnswer> push({required TaskSnapshot task, required String token, required String idempotencyKey});
}

@Service(isInternal: true)
final class RemoteServiceImpl extends ServiceImpl implements RemoteService {
  final ObservableInt _requests = ObservableInt(value: 0);
  final ObservableMap<String, int> _revisions = ObservableMap<String, int>();
  final ObservableObjectOrNull<String> _token = ObservableObjectOrNull<String>();

  @override
  Future<String> register() async {
    await sendRequest();
    return issueToken();
  }

  @override
  Future<RemoteAnswer> push({required TaskSnapshot task, required String token, required String idempotencyKey}) async {
    final number = await sendRequest();
    final body = answerOf(task: task, token: token, idempotencyKey: idempotencyKey, number: number);
    return readAnswer(body);
  }
}

extension on RemoteServiceImpl {
  Future<int> sendRequest() async {
    _requests.increment();
    final number = _requests.value;
    log.remote.sent(number: number, url: Configuration.apiUrl);
    await Future<void>.delayed(_latency);
    return number;
  }

  String issueToken() {
    final token = 'device-${_requests.value}';
    _token.value = token;
    return token;
  }

  String answerOf({
    required TaskSnapshot task,
    required String token,
    required String idempotencyKey,
    required int number,
  }) {
    final known = _revisions.value[idempotencyKey];
    if (known != null) return jsonEncode(RemoteAccepted(known).toJson());
    if (token != _token.value) return jsonEncode(const RemoteRejected(RemoteRejection.unauthorized).toJson());
    if (task.title.length > _titleLimit) return jsonEncode(const RemoteRejected(RemoteRejection.invalidTask).toJson());
    if (Configuration.remoteBusyEvery > 0 && number % Configuration.remoteBusyEvery == 0) {
      return jsonEncode(const RemoteRetryLater(_busyRetrySeconds).toJson());
    }
    final revision = _revisions.value.length + 1;
    _revisions[idempotencyKey] = revision;
    return jsonEncode(RemoteAccepted(revision).toJson());
  }

  RemoteAnswer readAnswer(String body) {
    final answer = RemoteAnswer.fromJson(jsonDecode(body));
    log.remote.answered(status: answer.runtimeType.toString());
    return answer;
  }
}
