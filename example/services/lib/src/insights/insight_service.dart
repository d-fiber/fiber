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

import '../clock/clock_service.dart';

part '../../gen/analytika/insights/insight_service.g.dart';
part '../../gen/jobs/insights/insight_service.g.dart';
part '../../gen/log/insights/insight_service.g.dart';

const Duration _trimPeriod = Duration(days: 1);
const Duration _callsKeptFor = Duration(days: 7);
const int _slowestShown = 10;

@Log(tag: 'insight')
abstract final class InsightLogs {
  @InfoLog('{calls} timed calls and {crashes} crashes deleted.')
  void cleared({required int calls, required int crashes});

  @DebugLog('{calls} timed calls older than a week deleted.')
  void trimmed({required int calls});
}

@Analytics(tag: 'insight')
abstract final class InsightAnalytics {
  @Track()
  void cleared({required int calls, required int crashes});
}

@Job(name: 'trim_insights')
final class TrimInsights extends JobTask {
  const TrimInsights();

  @override
  Duration? get every => _trimPeriod;

  @override
  JobPriority get priority => JobPriority.low;

  @override
  Future<JobOutcome> run(JobContext context) async {
    context.service<InsightService>().trim();
    return const JobOutcome.done();
  }
}

/// What the app learnt about itself on this device: the time of each call of the services, the crashes, and the
/// sessions, all kept on the device and never sent.
abstract interface class InsightService {
  /// The slowest calls of the services, the slowest first.
  Observable<List<ServiceCall>> get slowestCalls;

  /// The calls of the services that threw, the newest first.
  Observable<List<ServiceCall>> get failedCalls;

  /// How long each method of the services takes: its median, its 95th and 99th percentiles and its longest call.
  Observable<List<MethodTiming>> get timings;

  /// The crashes kept, gathered by kind and type, with how many ended the app.
  Observable<List<CrashGroup>> get crashes;

  /// How many sessions started since the first launch, this one included.
  Observable<int> get sessions;

  /// The session being recorded, null before it starts.
  Observable<AnalytikaSession?> get currentSession;

  /// Deletes every timed call and every crash, as the user asked, and gives how many were deleted.
  int clear();

  /// Deletes the timed calls older than a week, and gives how many were deleted.
  int trim();
}

@Service(isLazy: true)
final class InsightServiceImpl extends ServiceImpl implements InsightService {
  final ClockService _clock;

  InsightServiceImpl(this._clock);

  @override
  Observable<List<ServiceCall>> get slowestCalls => readSlowestCalls();

  @override
  Observable<List<ServiceCall>> get failedCalls => readFailedCalls();

  @override
  Observable<List<MethodTiming>> get timings => readTimings();

  @override
  Observable<List<CrashGroup>> get crashes => readCrashes();

  @override
  Observable<int> get sessions => readSessions();

  @override
  Observable<AnalytikaSession?> get currentSession => readCurrentSession();

  @override
  int clear() {
    final calls = deleteCalls();
    final crashCount = deleteCrashes();
    log.insight.cleared(calls: calls, crashes: crashCount);
    trackCleared(calls: calls, crashCount: crashCount);
    return calls + crashCount;
  }

  @override
  int trim() {
    final calls = deleteOldCalls();
    log.insight.trimmed(calls: calls);
    return calls;
  }
}

extension on InsightServiceImpl {
  CallSelection readSlowestCalls() => Chrono.slowest(_slowestShown);

  CallSelection readFailedCalls() => Chrono.failures;

  ChronoObservable<List<MethodTiming>> readTimings() => Chrono.all.timings;

  BlackboxObservable<List<CrashGroup>> readCrashes() => Blackbox.all.groups;

  AnalytikaObservable<int> readSessions() => analytika.session.count;

  AnalytikaObservable<AnalytikaSession?> readCurrentSession() => analytika.session.current;

  int deleteCalls() => Chrono.all.delete();

  int deleteCrashes() => Blackbox.all.delete();

  void trackCleared({required int calls, required int crashCount}) =>
      analytika.insight.cleared(calls: calls, crashes: crashCount);

  int deleteOldCalls() => Chrono.before(_clock.now().subtract(_callsKeptFor)).delete();
}
