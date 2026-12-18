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

import 'package:desktop_app/gen/app/routes.g.dart';
import 'package:desktop_app/gen/app/strings.g.dart';
import 'package:desktop_app/gen/widgets/widgets.g.dart' show IconButton;
import 'package:desktop_app/src/common/theme/theme.dart';
import 'package:fiber_app/fiber_app.dart';
import 'package:fiber_app/testing.dart';
import 'package:services/services.dart';
import 'package:services/testing.dart'
    show
        Analytika,
        AnalytikaInteraction,
        AppInfo,
        Daemon,
        DeviceHardware,
        DeviceNetwork,
        DeviceState,
        FiberServicesTestBed,
        Logan,
        NetworkKind;

Finder iconButtonWith(String tooltip) =>
    find.byWidgetPredicate((widget) => widget is IconButton && widget.tooltip == tooltip);

AppRoot buildApp() {
  return AppRoot(router: router(), title: () => S.common.name, theme: const Theme(), strings: S.delegate);
}

Future<FiberServicesTestBed> startApp(WidgetTester tester) async {
  final bed = await tester.runAsync(
    () => FiberServicesTestBed.start(
      initialize: FiberServices.initialize,
      dispose: () async => tester.runAsync(FiberServices.dispose),
    ),
  );
  await tester.pumpAppRoot(buildApp());
  await tester.pumpAndSettle();
  return bed!;
}

Future<void> addTaskThroughForm({required WidgetTester tester, required String title, required String cost}) async {
  await tester.tap(iconButtonWith(S.tasks.add));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const ValueKey<String>('title')), title);
  await tester.enterText(find.byKey(const ValueKey<String>('cost')), cost);
  await tester.tap(find.text(S.add.save));
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

void reportNetwork(DeviceNetwork network) {
  Daemon.instance.debugOverride(DeviceState(app: _app, hardware: _hardware, network: network));
  addTearDown(() => Daemon.instance.debugOverride(null));
}

const DeviceNetwork wifi = DeviceNetwork(kind: NetworkKind.wifi, isOnline: true, isMetered: false);

const DeviceNetwork offline = DeviceNetwork(kind: NetworkKind.wifi, isOnline: false, isMetered: false);

List<String> loggedMessages() => Logan.logs.ofCurrentRun.value.reversed.map((entry) => entry.message).toList();

List<AnalytikaInteraction> currentInteractions() =>
    Analytika.interactions.ofSession(Analytika.sessions.currentId!).value;

const AppInfo _app = AppInfo(name: 'Tasks', packageName: 'dev.fiber.tasks', version: '1.0.0', buildNumber: '1');

const DeviceHardware _hardware = DeviceHardware(
  manufacturer: 'Apple',
  model: 'MacBook Pro',
  osName: 'macOS',
  osVersion: '15',
);
