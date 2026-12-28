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

import 'package:fiber_app/desktop.dart';
import 'package:services/services.dart';

import '../../../../gen/app/strings.g.dart';

part '../../../../gen/log/settings/insights/insights_provider.g.dart';

const int _failedShown = 20;

@Log(tag: 'insights')
abstract final class InsightsLogs {
  @InfoLog('Insights cleared from the settings: {deleted} entries.')
  void cleared({required int deleted});
}

final class InsightsState {
  List<ServiceCall> slowestCalls;
  List<ServiceCall> _failedCalls;
  List<CrashGroup> crashes;
  int sessions;
  FunnelReport _funnel;
  Duration? _timeToFirstCompletion;
  int? cleared;

  InsightsState({
    required this.slowestCalls,
    required this._failedCalls,
    required this.crashes,
    required this.sessions,
    required this._funnel,
    required this._timeToFirstCompletion,
  });
}

final class InsightsProvider extends ProviderNotifier<InsightsState> {
  final _insight = Services.insights.insight;
  final _tasks = Services.tasks.task;

  InsightsProvider()
    : super(
        InsightsState(
          slowestCalls: Services.insights.insight.slowestCalls.value,
          failedCalls: Services.insights.insight.failedCalls.value,
          crashes: Services.insights.insight.crashes.value,
          sessions: Services.insights.insight.sessions.value,
          funnel: Services.tasks.task.completionFunnel.value,
          timeToFirstCompletion: Services.tasks.task.timeToFirstCompletion.value,
        ),
      ) {
    _insight.slowestCalls.stream.listen(_onSlowestCalls).store(this);
    _insight.failedCalls.stream.listen(_onFailedCalls).store(this);
    _insight.crashes.stream.listen(_onCrashes).store(this);
    _insight.sessions.stream.listen(_onSessions).store(this);
    _tasks.completionFunnel.stream.listen(_onFunnel).store(this);
    _tasks.timeToFirstCompletion.stream.listen(_onTimeToFirstCompletion).store(this);
  }

  void clear() {
    final deleted = _insight.clear();
    log.insights.cleared(deleted: deleted);
    state.cleared = deleted;
    notifyListeners();
  }

  void _onSlowestCalls(List<ServiceCall> calls) {
    if (listEquals(calls, state.slowestCalls)) return;
    state.slowestCalls = calls;
    notifyListeners();
  }

  void _onFailedCalls(List<ServiceCall> calls) {
    if (listEquals(calls, state._failedCalls)) return;
    state._failedCalls = calls;
    notifyListeners();
  }

  void _onCrashes(List<CrashGroup> crashes) {
    if (listEquals(crashes, state.crashes)) return;
    state.crashes = crashes;
    notifyListeners();
  }

  void _onSessions(int sessions) {
    if (sessions == state.sessions) return;
    state.sessions = sessions;
    notifyListeners();
  }

  void _onFunnel(FunnelReport funnel) {
    if (funnel == state._funnel) return;
    state._funnel = funnel;
    notifyListeners();
  }

  void _onTimeToFirstCompletion(Duration? duration) {
    if (duration == state._timeToFirstCompletion) return;
    state._timeToFirstCompletion = duration;
    notifyListeners();
  }
}

extension InsightsStateExtension on InsightsState {
  List<ServiceCall> get failedCalls => _failedCalls.take(_failedShown).toList();

  String get sessionsText => Format.number.integer(sessions);

  int get added => (_funnel.steps.firstOrNull?.reached).orZero;

  int get completed => (_funnel.steps.lastOrNull?.reached).orZero;

  String get completionText {
    final steps = _funnel.steps;
    if (steps.length < 2 || added == 0) return S.insights.noFunnel;
    return '$completed / $added · ${Format.number.percent(ratio: completed / added)}';
  }

  String get timeToFirstCompletionText {
    final duration = _timeToFirstCompletion;
    return duration == null ? S.insights.noCompletion : Format.duration.short(duration: duration);
  }

  String? get clearedText {
    final count = cleared;
    return count == null ? null : '${S.insights.cleared}: $count';
  }
}
