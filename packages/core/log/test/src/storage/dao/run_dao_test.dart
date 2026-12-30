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

import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/storage/search/entry_filter.dart';
import 'package:fiber_log/src/storage/value/run_ending.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/log_rows.dart';

void main() {
  setUp(initializeStorage);

  test('a run inserted is found with every field as given', () {
    // Arrange
    final row = runRow(id: 'a', startedAt: DateTime.utc(2026, 11, 27, 9));

    // Act
    LogStorage.runs.insert(row);

    // Assert
    final found = LogStorage.runs.key(const RunId('a')).get();
    expect(found?.startedAt, DateTime.utc(2026, 11, 27, 9));
    expect(found?.ending, RunEnding.running);
    expect(found?.endedAt, isNull);
    expect(found?.app, '{}');
  });

  test('a second run with the same id is refused', () {
    // Arrange
    final row = runRow(id: 'a', startedAt: DateTime.utc(2026, 11, 27));
    LogStorage.runs.insert(row);

    // Act
    void insertAgain() => LogStorage.runs.insert(row);

    // Assert
    expect(insertAgain, throwsA(isA<DatabaseWriteRejectedError>()));
  });

  test('latest gives the runs the last launched first, and previous gives the last '
      'one launched other than a run', () {
    // Arrange
    for (final id in ['first', 'second', 'third']) {
      LogStorage.runs.insert(runRow(id: id, startedAt: DateTime.utc(2026)));
    }

    // Act
    final latest = LogStorage.runs.latest().map((row) => row.id.value).toList();

    // Assert
    expect(latest, ['third', 'second', 'first']);
    expect(LogStorage.runs.previous(const RunId('third')), const RunId('second'));
    expect(LogStorage.runs.previous(const RunId('first')), const RunId('third'));
  });

  test('describe and end change only the run they name', () {
    // Arrange
    LogStorage.runs
      ..insert(runRow(id: 'a', startedAt: DateTime.utc(2026)))
      ..insert(runRow(id: 'b', startedAt: DateTime.utc(2026)));

    // Act
    LogStorage.runs
      ..describe(run: const RunId('a'), app: '{"v":1}', device: '{"os":2}')
      ..end(run: const RunId('a'), ending: RunEnding.closed, endedAt: DateTime.utc(2026, 1, 2));

    // Assert
    final a = LogStorage.runs.key(const RunId('a')).get();
    final b = LogStorage.runs.key(const RunId('b')).get();
    expect(a?.app, '{"v":1}');
    expect(a?.device, '{"os":2}');
    expect(a?.ending, RunEnding.closed);
    expect(a?.endedAt, DateTime.utc(2026, 1, 2));
    expect(b?.app, '{}');
    expect(b?.ending, RunEnding.running);
  });

  test('unfinished gives the runs still running but the one it keeps', () {
    // Arrange
    LogStorage.runs
      ..insert(runRow(id: 'stopped', startedAt: DateTime.utc(2026)))
      ..insert(runRow(id: 'closed', startedAt: DateTime.utc(2026), ending: RunEnding.closed))
      ..insert(runRow(id: 'current', startedAt: DateTime.utc(2026)));

    // Act
    final unfinished = LogStorage.runs.unfinished(const RunId('current')).get();

    // Assert
    expect(unfinished.map((row) => row.id).toList(), [const RunId('stopped')]);
  });

  test('empty(...).delete() deletes the empty runs ended before the cutoff, never the '
      'one it keeps nor a run with entries', () {
    // Arrange
    final cutoff = DateTime.utc(2026, 6);
    for (final id in ['empty', 'full', 'recent', 'current']) {
      LogStorage.runs.insert(
        runRow(
          id: id,
          startedAt: DateTime.utc(2026),
          ending: RunEnding.closed,
          endedAt: id == 'recent' ? DateTime.utc(2026, 7) : DateTime.utc(2026),
        ),
      );
    }
    writeMessages(run: const RunId('full'), messages: ['Kept.']);

    // Act
    final deleted = LogStorage.runs.empty(keep: const RunId('current'), endedBefore: cutoff).delete();

    // Assert
    expect(deleted, 1);
    expect(LogStorage.runs.latest().map((row) => row.id.value).toList(), ['current', 'recent', 'full']);
  });

  test('empty(...).delete() without a cutoff deletes every empty run but the one it '
      'keeps', () {
    // Arrange
    for (final id in ['a', 'b', 'current']) {
      LogStorage.runs.insert(runRow(id: id, startedAt: DateTime.utc(2026)));
    }

    // Act
    final deleted = LogStorage.runs.empty(keep: const RunId('current')).delete();

    // Assert
    expect(deleted, 2);
    expect(LogStorage.runs.latest().map((row) => row.id.value).toList(), ['current']);
  });

  test('key(run).delete() takes the contexts and the entries of the run with it', () {
    // Arrange
    LogStorage.runs.insert(runRow(id: 'a', startedAt: DateTime.utc(2026)));
    writeMessages(run: const RunId('a'), messages: ['One.', 'Two.']);

    // Act
    LogStorage.runs.key(const RunId('a')).delete();

    // Assert
    expect(LogStorage.runs.key(const RunId('a')).get(), isNull);
    expect(LogStorage.contexts.all.count(), 0);
    expect(LogStorage.entries.where(const EntryFilter()).count(), 0);
  });
}
