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
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' hide Database;

import '../support/fake_device_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => Database.initialize(database: sqlite3.openInMemory()));

  tearDown(() async {
    await Analytika.dispose();
    await Database.dispose();
  });

  test('initialize reads the device it is given', () async {
    // Arrange
    final device = FakeDeviceSource('9.9.9');

    // Act
    await Analytika.initialize(device: device);
    await waitForAnalytikaDescription();

    // Assert
    expect(Analytika.sessions.current.value?.appVersion, '9.9.9');
  });

  test('initialize with no device reads a device that reports nothing', () async {
    // Arrange
    final second = FakeDeviceSource('9.9.9');
    await Analytika.initialize(device: second);
    await waitForAnalytikaDescription();
    await Analytika.dispose();

    // Act
    await Analytika.initialize();
    await waitForAnalytikaDescription();

    // Assert
    expect(Analytika.sessions.current.value?.appVersion, isNull);
  });
}
