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
import 'package:desktop_app/src/features/settings/device/device_provider.dart';
import 'package:fiber_app/desktop.dart';
import 'package:fiber_app/testing.dart';
import 'package:services/gen/fakes.g.dart';
import 'package:services/services.dart';
import 'package:services/testing.dart' show BatteryState, NetworkKind;

import '../../support/fake_services.dart';

final class _Phone {
  final ObservableObjectOrNull<DeviceNetwork> network = ObservableObjectOrNull<DeviceNetwork>(
    value: const DeviceNetwork(kind: NetworkKind.cellular, isOnline: true, isMetered: true),
  );
  final ObservableObject<PermissionStatus> notifications = ObservableObject<PermissionStatus>(
    value: PermissionStatus.notDetermined,
  );
  final ObservableBoolean isFeedbackAsked = ObservableBoolean(true);
  int settingsShown = 0;

  DeviceService get service => FakeDeviceService(
    network: network.observable(),
    battery: const Observable<DeviceBattery?>.constant(
      DeviceBattery(level: 80, state: BatteryState.charging, isPowerSaving: false),
    ),
    thermal: const Observable<ThermalState?>.constant(ThermalState.fair),
    memory: const Observable<DeviceMemory?>.constant(null),
    app: const Observable<AppInfo?>.constant(
      AppInfo(name: 'Tasks', packageName: 'dev.fiber.tasks', version: '1.2.0', buildNumber: '7'),
    ),
    launches: const Observable<int>.constant(4),
    notifications: notifications.observable(),
    isNotificationsRationaleNeeded: const Observable<bool>.constant(false),
    isFeedbackAsked: isFeedbackAsked.observable(),
    allowNotifications: () async => notifications.value = PermissionStatus.permanentlyDenied,
    showNotificationSettings: () async => settingsShown++,
    dismissFeedback: () => isFeedbackAsked.value = false,
  );
}

void main() {
  setUp(resetProviderStats);

  notifierTest<DeviceProvider>(
    'the device reads as the user says it',
    build: () => withFakes(device: _Phone().service, build: DeviceProvider.new),
    expectNotifies: 0,
    verify: (provider) {
      expect(provider.state.networkText, '${S.device.cellular} · ${S.device.metered}');
      expect(provider.state.batteryText, contains(S.device.charging));
      expect(provider.state.thermalText, S.device.thermalFair);
      expect(provider.state.memoryText, S.device.unknown);
      expect(provider.state.appText, 'Tasks 1.2.0+7');
      expect(provider.state.launchesText, '4');
      expect(provider.state.isNotificationsAskable, isTrue);
    },
  );

  final offline = _Phone();
  notifierTest<DeviceProvider>(
    'losing the network notifies once',
    build: () => withFakes(device: offline.service, build: DeviceProvider.new),
    act: (_) async {
      offline.network.value = const DeviceNetwork(kind: NetworkKind.none, isOnline: false, isMetered: false);
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) => expect(provider.state.networkText, S.device.offline),
  );

  final refusing = _Phone();
  notifierTest<DeviceProvider>(
    'notifications refused for good point to the settings of the system',
    build: () => withFakes(device: refusing.service, build: DeviceProvider.new),
    act: (provider) async {
      await provider.allowNotifications();
      await pumpEventQueue();
      await provider.showNotificationSettings();
    },
    expectNotifies: 1,
    verify: (provider) {
      expect(provider.state.notificationsText, S.device.blocked);
      expect(provider.state.isNotificationsBlocked, isTrue);
      expect(refusing.settingsShown, 1);
    },
  );

  final shaken = _Phone();
  notifierTest<DeviceProvider>(
    'the feedback asked by a shake goes once dismissed',
    build: () => withFakes(device: shaken.service, build: DeviceProvider.new),
    act: (provider) async {
      provider.dismissFeedback();
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) => expect(provider.state.isFeedbackAsked, isFalse),
  );
}
