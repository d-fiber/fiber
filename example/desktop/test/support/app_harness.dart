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
import 'package:desktop_app/gen/theme/theme.g.dart';
import 'package:desktop_app/gen/widgets/widgets.g.dart' show IconButton;
import 'package:fiber_app/desktop.dart';
import 'package:fiber_app/testing.dart';
import 'package:services/services.dart';
import 'package:services/testing.dart'
    show Analytika, AnalytikaInteraction, DeviceNetwork, FiberServicesTestBed, NetworkKind;

Finder iconButtonWith(String tooltip) =>
    find.byWidgetPredicate((widget) => widget is IconButton && widget.tooltip == tooltip);

Desktop buildApp() {
  return Desktop(router: router(), title: () => S.common.name, theme: const Theme(), strings: S.delegate);
}

Future<FiberServicesTestBed> startApp(WidgetTester tester) async {
  final bed = await FiberServices.startForTest(tester: tester);
  await tester.pumpApp(buildApp());
  await tester.pumpAndSettle();
  return bed;
}

Future<void> useMediaStore(WidgetTester tester) => tester.runAsync(Services.storage.storage.trim);

Future<void> addTaskThroughForm({required WidgetTester tester, required String title, required String cost}) async {
  await tester.tap(iconButtonWith(S.tasks.add));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const ValueKey<String>('title')), title);
  await tester.enterText(find.byKey(const ValueKey<String>('cost')), cost);
  await tester.tap(find.text(S.taskForm.save));
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

const Duration serverAnswer = Duration(milliseconds: 600);

Future<void> openSettings({required WidgetTester tester, required String section}) async {
  await tester.tap(iconButtonWith(S.common.settings));
  await tester.pumpAndSettle();
  await tester.tap(find.text(section));
  await waitForServices(tester);
}

Future<void> waitForServices(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(serverAnswer));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

const DeviceNetwork offline = DeviceNetwork(kind: NetworkKind.wifi, isOnline: false, isMetered: false);

List<AnalytikaInteraction> currentInteractions() => Analytika.interactions.session(Analytika.sessions.currentId!).value;
