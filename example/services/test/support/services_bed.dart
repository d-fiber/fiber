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

import 'package:fiber_services/testing.dart';
import 'package:services/services.dart';

Future<FiberServicesTestBed> startServices([
  MemoryPreferencesStorage? preferences,
]) => FiberServicesTestBed.start(
  initialize: FiberServices.initialize,
  dispose: FiberServices.dispose,
  preferences: preferences,
);

void reportNetwork(DeviceNetwork? network) {
  Daemon.instance.debugOverride(
    DeviceState(app: _app, hardware: _hardware, network: network),
  );
  addTearDown(() => Daemon.instance.debugOverride(null));
}

const AppInfo _app = AppInfo(
  name: 'Tasks',
  packageName: 'dev.fiber.tasks',
  version: '1.0.0',
  buildNumber: '1',
);

const DeviceHardware _hardware = DeviceHardware(
  manufacturer: 'Google',
  model: 'Pixel 8',
  osName: 'Android',
  osVersion: '15',
);

const DeviceNetwork wifi = DeviceNetwork(
  kind: NetworkKind.wifi,
  isOnline: true,
  isMetered: false,
);

const DeviceNetwork cellular = DeviceNetwork(
  kind: NetworkKind.cellular,
  isOnline: true,
  isMetered: true,
);

const DeviceNetwork captiveWifi = DeviceNetwork(
  kind: NetworkKind.wifi,
  isOnline: false,
  isMetered: false,
);

List<String> loggedMessages() => [
  for (final entry in Logan.logs.ofCurrentRun.value.reversed) entry.message,
];

List<AnalytikaEventName> trackedEvents() => Analytika.events
    .ofSession(Analytika.sessions.currentId!)
    .value
    .map((event) => event.name)
    .toList();

const Cost bread = Cost(minorUnits: 250, currencyCode: 'EUR');

const Cost flowers = Cost(minorUnits: 1200, currencyCode: 'EUR');
