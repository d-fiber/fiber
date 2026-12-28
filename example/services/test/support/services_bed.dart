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

import 'package:fiber_services/fiber_services.dart';
import 'package:fiber_services/testing.dart';
import 'package:services/services.dart';

const Cost bread = Cost(minorUnits: 250, currencyCode: 'EUR');

const Cost flowers = Cost(minorUnits: 1200, currencyCode: 'EUR');

const DeviceNetwork wifi = DeviceNetwork(
  kind: NetworkKind.wifi,
  reachability: NetworkReachability.online,
  isMetered: false,
);

Future<FiberServicesTestBed> startServices({MemoryPreferencesStorage? preferences}) async {
  final bed = await FiberServices.startForTest(preferences: preferences);
  addTearDown(NetworkMediaStore.dispose);
  return bed;
}

void reportNetwork(DeviceNetwork? network) {
  Daemon.instance.debugOverride(DeviceState(network: network, app: AppInfo.unknown, hardware: DeviceHardware.unknown));
  addTearDown(() => Daemon.instance.debugOverride(null));
}

Future<void> goOnline(DeviceNetwork network) async {
  reportNetwork(network);
  await pumpEventQueue();
  await Jobs.idle;
  await settleSync();
}

Future<void> settleSync() async {
  await Services.cloud.sync.isSyncing.stream.firstWhere((isSyncing) => !isSyncing);
  await Jobs.idle;
}
