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

import 'package:fiber_backend_engine/kit.dart';
import 'package:test/test.dart';

const Duration _first = Duration(seconds: 1);
const Duration _max = Duration(minutes: 5);

JobVerdict _verdictOf({required JobCase jobCase, int attempt = 1, int retries = 3}) =>
    jobVerdict(jobCase, attempt: attempt, retries: retries, first: _first, max: _max);

void main() {
  test('lists the values of the policy, the lifetime of an upload among them', () {
    // Act
    final table = policyTable();

    // Assert
    expect(table, contains('uploads.lifetime_ms'));
    expect(table['uploads.lifetime_ms'], isPositive);
  });

  test('parks a failed job for another try while it has tries left', () {
    // Act
    final verdict = _verdictOf(jobCase: const JobFailedCase());

    // Assert
    expect(verdict.isParked, isTrue);
    expect(verdict.attempt, 2);
    expect(verdict.delay, greaterThan(Duration.zero));
    expect(verdict.delay, lessThanOrEqualTo(_max));
  });

  test('buries a failed job once its retries are spent, and says why', () {
    // Act
    final verdict = _verdictOf(jobCase: const JobFailedCase(), attempt: 4);

    // Assert
    expect(verdict.isParked, isFalse);
    expect(verdict.attempt, 0);
    expect(verdict.reason, isNotEmpty);
  });

  test('never tries a discarded job again', () {
    // Act
    final verdict = _verdictOf(jobCase: const JobDiscardedCase());

    // Assert
    expect(verdict.isParked, isFalse);
  });

  test('parks a snoozed job for the delay it asked', () {
    // Act
    final verdict = _verdictOf(jobCase: const JobSnoozedCase(Duration(seconds: 30)));

    // Assert
    expect(verdict.isParked, isTrue);
    expect(verdict.delay, const Duration(seconds: 30));
  });

  test('parks a throttled job at least for the wait of its limit', () {
    // Act
    final verdict = _verdictOf(jobCase: const JobThrottledCase(wait: Duration(seconds: 2), isOneBucket: true));

    // Assert
    expect(verdict.isParked, isTrue);
    expect(verdict.delay, greaterThanOrEqualTo(const Duration(seconds: 2)));
  });

  test('retries a serialization failure of Postgres, and nothing else', () {
    // Act
    final conflict = serializableRetry(code: '40001', attempt: 1);
    final other = serializableRetry(code: '23505', attempt: 1);

    // Assert
    expect(conflict, isNotNull);
    expect(other, isNull);
  });
}
