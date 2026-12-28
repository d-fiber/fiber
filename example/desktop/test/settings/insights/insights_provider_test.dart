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

import 'package:desktop_app/gen/app/strings.g.dart';
import 'package:desktop_app/src/features/settings/insights/insights_provider.dart';
import 'package:fiber_app/desktop.dart';
import 'package:fiber_app/testing.dart';
import 'package:services/gen/fakes.g.dart';
import 'package:services/services.dart';
import 'package:services/testing.dart' show AnalytikaEventName, Funnel, FunnelStep, FunnelStepReport;

import '../../support/fake_services.dart';
import '../../support/task_board.dart';

const FunnelStep _added = FunnelStep.event(AnalytikaEventName('task_added'));
const FunnelStep _completed = FunnelStep.event(AnalytikaEventName('task_completed'));

FunnelReport _funnelOf({required int added, required int completed}) => FunnelReport(
  funnel: const Funnel(steps: <FunnelStep>[_added, _completed]),
  sessions: added,
  steps: <FunnelStepReport>[
    FunnelStepReport(step: _added, reached: added, dropOff: 0, conversion: added == 0 ? 0 : 1),
    FunnelStepReport(
      step: _completed,
      reached: completed,
      dropOff: added - completed,
      conversion: added == 0 ? 0 : completed / added,
    ),
  ],
);

final class _Insights {
  final ObservableInt sessions = ObservableInt(value: 3);
  int clears = 0;

  InsightService get service => FakeInsightService(
    slowestCalls: const Observable<List<ServiceCall>>.constant(<ServiceCall>[]),
    failedCalls: const Observable<List<ServiceCall>>.constant(<ServiceCall>[]),
    crashes: const Observable<List<CrashGroup>>.constant(<CrashGroup>[]),
    sessions: sessions.observable(),
    clear: () {
      clears++;
      return 12;
    },
  );
}

TaskBoard _boardWith({required FunnelReport funnel, Duration? firstCompletion}) => TaskBoard()
  ..completionFunnel.value = funnel
  ..timeToFirstCompletion.value = firstCompletion;

void main() {
  setUp(resetProviderStats);

  notifierTest<InsightsProvider>(
    'the insights read the sessions and the completion of the tasks',
    build: () => withFakes(
      insight: _Insights().service,
      tasks: _boardWith(funnel: _funnelOf(added: 4, completed: 1), firstCompletion: const Duration(minutes: 5)),
      build: InsightsProvider.new,
    ),
    expectNotifies: 0,
    verify: (provider) {
      expect(provider.state.sessionsText, '3');
      expect(provider.state.added, 4);
      expect(provider.state.completed, 1);
      expect(provider.state.completionText, startsWith('1 / 4'));
      expect(provider.state.timeToFirstCompletionText, isNot(S.insights.noCompletion));
      expect(provider.state.slowestCalls, isEmpty);
    },
  );

  notifierTest<InsightsProvider>(
    'before the first task the funnel and the first completion say so',
    build: () => withFakes(
      insight: _Insights().service,
      tasks: _boardWith(funnel: _funnelOf(added: 0, completed: 0)),
      build: InsightsProvider.new,
    ),
    verify: (provider) {
      expect(provider.state.completionText, S.insights.noFunnel);
      expect(provider.state.timeToFirstCompletionText, S.insights.noCompletion);
      expect(provider.state.clearedText, isNull);
    },
  );

  final insights = _Insights();
  notifierTest<InsightsProvider>(
    'clearing deletes the calls and the crashes and tells how many',
    build: () => withFakes(
      insight: insights.service,
      tasks: _boardWith(funnel: _funnelOf(added: 0, completed: 0)),
      build: InsightsProvider.new,
    ),
    act: (provider) async => provider.clear(),
    expectNotifies: 1,
    verify: (provider) {
      expect(insights.clears, 1);
      expect(provider.state.clearedText, '${S.insights.cleared}: 12');
    },
  );
}
