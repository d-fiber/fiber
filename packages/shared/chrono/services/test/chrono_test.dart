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

import 'package:clock/clock.dart';
import 'package:fiber_chrono/fiber_chrono.dart' show DeviceSnapshots;
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_services_chrono/fiber_services_chrono.dart';
import 'package:flutter_test/flutter_test.dart';

const ChronoMember _load = ChronoMember(service: 'CartService', method: 'load');
const ChronoMember _charge = ChronoMember(service: 'PaymentService', method: 'charge');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Database.initialize(isInMemory: true);
    addTearDown(Database.dispose);
    await Chrono.initialize();
    addTearDown(Chrono.dispose);
  });

  test('the generated calls are timed and read back by service and method', () async {
    // Arrange
    Chrono.timeCall(member: _load, call: () => 1);
    await Chrono.timeFuture(member: _charge, call: () async => 2);

    // Act
    Chrono.flush();

    // Assert
    expect(Chrono.all.count.value, 2);
    expect(Chrono.service('PaymentService').value.single.method, 'charge');
    expect(Chrono.method(service: 'CartService', method: 'load').count.value, 1);
    expect(Chrono.latest(1).value, hasLength(1));
    expect(Chrono.slowest(5).value, hasLength(2));
    expect(Chrono.isRecording.value, isTrue);
  });

  test('a manual measure is kept under its scope and name', () async {
    // Arrange
    final value = Chrono.measure(name: 'resize_photo', run: () => 3);
    final later = await Chrono.measureAsync(scope: 'sync', name: 'upload', run: () async => 4);

    // Act
    Chrono.flush();

    // Assert
    expect(value + later, 7);
    expect(Chrono.method(service: 'app', method: 'resize_photo').count.value, 1);
    expect(Chrono.service('sync').value.single.method, 'upload');
  });

  test('the calls after, before and between dates are read and deleted', () {
    // Arrange
    Chrono.timeCall(member: _load, call: () => 1);
    Chrono.flush();
    final startedAt = Chrono.all.value.single.startedAt;

    // Act
    final after = Chrono.after(startedAt).count.value;
    final before = Chrono.before(startedAt).count.value;
    final between = Chrono.between(start: startedAt, end: clock.now().add(const Duration(days: 1))).delete();

    // Assert
    expect(after, 1);
    expect(before, 0);
    expect(between, 1);
    expect(Chrono.all.count.value, 0);
  });

  test('failures, offline calls, a call by id and its tree are read', () async {
    // Arrange
    DeviceSnapshots.instance.current = const DeviceSnapshot(reachability: SnapshotReachability.offline);
    expect(
      () => Chrono.timeCall<void>(member: _charge, call: () => throw const FormatException('refused')),
      throwsFormatException,
    );
    await Chrono.timeRoot(
      member: _load,
      origin: CallOrigin.startup,
      call: () async => Chrono.timeCall(member: _charge, call: () => 1),
    );
    Chrono.flush();
    final root = Chrono.method(service: 'CartService', method: 'load').value.single;

    // Act
    final failures = Chrono.failures.value;
    final offline = Chrono.offline.count.value;
    final found = Chrono.key(root.id).value;
    final tree = Chrono.key(root.id).tree.value;

    // Assert
    expect(failures.single.errorType, 'FormatException');
    expect(offline, 3);
    expect(found?.origin, CallOrigin.startup);
    expect(tree?.children.single.call.method, 'charge');
    DeviceSnapshots.instance.current = DeviceSnapshot.unknown;
  });

  test('isInitialized is true once initialized, and false once disposed', () async {
    // Arrange
    final isInitializedBefore = Chrono.isInitialized.value;

    // Act
    await Chrono.dispose();

    // Assert
    expect(isInitializedBefore, isTrue);
    expect(Chrono.isInitialized.value, isFalse);
  });
}
