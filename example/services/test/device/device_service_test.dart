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
import 'package:fiber_app_services/testing.dart';
import 'package:services/services.dart';
import 'package:services/src/device/device_service.dart';

import '../support/services_bed.dart';

const AppInfo _app = AppInfo(name: 'Example', packageName: 'dev.caleb.example', version: '1.1.0', buildNumber: '7');

void _reportApp() {
  Daemon.instance.debugOverride(
    const DeviceState(
      app: _app,
      hardware: DeviceHardware.unknown,
      battery: DeviceBattery(level: 42, state: BatteryState.discharging, isPowerSaving: true),
    ),
  );
  addTearDown(() => Daemon.instance.debugOverride(null));
}

void main() {
  test('each launch is counted, logged and recorded', () async {
    // Arrange
    final preferences = MemoryPreferencesStorage(<String, String>{'launches': '2'});

    // Act
    await startServices(preferences: preferences);

    // Assert
    expect(Services.device.device.launches.value, 3);
    expect(Services.analytika.device.launched.sent, [const DeviceLaunchedSent(isUpdate: false)]);
  });

  test('a launch of a new version is logged as an update', () async {
    // Arrange
    _reportApp();
    final preferences = MemoryPreferencesStorage(<String, String>{'last_version': '"1.0.0"'});

    // Act
    await startServices(preferences: preferences);

    // Assert
    expect(Logan.logs.messagesOfCurrentRun, contains('Updated from 1.0.0 to 1.1.0.'));
    expect(Services.analytika.device.launched.sent, [const DeviceLaunchedSent(isUpdate: true)]);
    expect(preferences.values['last_version'], '"1.1.0"');
  });

  test('the parts of the device are read from Daemon', () async {
    // Arrange
    _reportApp();

    // Act
    await startServices();

    // Assert
    expect(await Daemon.instance.battery.read(), isNotNull);
    expect(Services.device.device.app.value?.version, '1.1.0');
    expect(Services.device.device.battery.value?.level, 42);
  });

  test('the answer to the notifications is given back, logged and recorded', () async {
    // Arrange
    final bed = await startServices();
    bed.permissions.notifications.answers = <PermissionStatus>[PermissionStatus.granted];

    // Act
    final status = await Services.device.device.allowNotifications();

    // Assert
    expect(status, PermissionStatus.granted);
    expect(bed.permissions.notifications.requests, hasLength(1));
    expect(Services.analytika.device.notificationsAnswered.sent, [
      const DeviceNotificationsAnsweredSent(status: PermissionStatus.granted),
    ]);
  });

  test('the feedback asked by a shake can be dismissed', () async {
    // Arrange
    await startServices();

    // Act
    Services.device.device.dismissFeedback();

    // Assert
    expect(Services.device.device.isFeedbackAsked.value, isFalse);
  });
}
