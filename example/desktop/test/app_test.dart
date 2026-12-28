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
import 'package:desktop_app/gen/theme/theme.g.dart';
import 'package:desktop_app/gen/widgets/widgets.g.dart' show Bounceable, Pressable, Switch;
import 'package:desktop_app/src/features/tasks/tasks/widgets/total_tile.dart';
import 'package:fiber_app/desktop.dart';
import 'package:fiber_app/testing.dart';
import 'package:material_ui/material_ui.dart' show Brightness, Locale, TextInputAction, Title;
import 'package:services/services.dart';
import 'package:services/testing.dart'
    show Analytika, Daemon, DeviceNetwork, LogBookTestingExtension, Logan, ScreenArrival, TapInteraction;

import 'support/app_harness.dart';
import 'support/sync_desk.dart';
import 'support/task_board.dart';

Finder _markOf(IconGlyph icon) => find.byWidgetPredicate((widget) => widget is RawIcon && widget.icon == icon);

const Duration _serverAnswer = Duration(milliseconds: 600);

void main() {
  testWidgets('the app opens on an empty list with its services ready', (tester) async {
    await startApp(tester);

    expect(find.text(S.tasks.empty), findsOneWidget);
    expect(find.text('${S.tasks.openTotal}: €0.00'), findsOneWidget);
    expect(find.text('${S.tasks.budget}: €50.00'), findsOneWidget);
    expect(FiberServices.isInitialized.value, isTrue);
    expect(AnalytikaApp.isRunning.value, isTrue);
  });

  testWidgets('the app takes its name from the first row of the strings, in every language', (tester) async {
    tester.platformDispatcher.localesTestValue = const <Locale>[Locale('fr', 'FR')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await startApp(tester);

    expect(tester.widget<Title>(find.byType(Title)).title, 'Tasks');
    expect(S.languageOf(Language.en).common.name, 'Tasks');
    expect(S.languageOf(Language.fr).common.name, 'Tasks');
  });

  testWidgets('the app speaks the language of the computer and follows it when it changes', (tester) async {
    tester.platformDispatcher.localesTestValue = const <Locale>[Locale('fr', 'FR')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await startApp(tester);

    expect(find.text("Rien à faire pour l'instant."), findsOneWidget);

    tester.platformDispatcher.localesTestValue = const <Locale>[Locale('de'), Locale('en', 'GB')];
    await tester.pumpAndSettle();

    expect(find.text('Nothing to do yet.'), findsOneWidget);
  });

  testWidgets('the app shows its theme in the dark mode of the system', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await startApp(tester);

    expect(Theme.colors.isDark, isTrue);
    expect(Theme.colors.action.primary, const Color(0xFFFA062B));
    expect(Theme.colors.feedback.warning, const Color(0xFFFD7F2B));
    final total = tester.widget<RawText>(find.widgetWithText(RawText, '${S.tasks.openTotal}: €0.00'));
    expect(total.color, Theme.colors.action.primary);
  });

  testWidgets('a task added through the form is listed, priced and stored', (tester) async {
    final bed = await startApp(tester);

    await addTaskThroughForm(tester: tester, title: 'Buy flowers', cost: '12.5');

    expect(find.text('Buy flowers'), findsOneWidget);
    expect(find.text('€12.50'), findsOneWidget);
    expect(find.text('${S.tasks.openTotal}: €12.50'), findsOneWidget);
    final rows = bed.database.select('SELECT title FROM services_items');
    expect(rows.single['title'], 'Buy flowers');
    expect(Logan.logs.messagesOfCurrentRun, contains('Task added.'));
  });

  testWidgets('a task over the budget flips the mark of the total to a warning', (tester) async {
    await startApp(tester);
    expect(_markOf(FamilyIcons.checkmarkCircle.current), findsOneWidget);

    await addTaskThroughForm(tester: tester, title: 'Buy a bike', cost: '60');

    expect(_markOf(FamilyIcons.exclamationmarkCircle.current), findsOneWidget);
    expect(_markOf(FamilyIcons.checkmarkCircle.current), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a cost written with a comma is read as a decimal', (tester) async {
    await startApp(tester);

    await addTaskThroughForm(tester: tester, title: 'Buy bread', cost: '2,50');

    expect(find.text('Buy bread'), findsOneWidget);
    expect(find.text('€2.50'), findsOneWidget);
  });

  testWidgets('an empty cost adds a task that costs nothing', (tester) async {
    await startApp(tester);

    await addTaskThroughForm(tester: tester, title: 'Call grandma', cost: '');

    expect(find.text('Call grandma'), findsOneWidget);
    expect(find.text('€0.00'), findsOneWidget);
  });

  testWidgets('Enter in the form saves the task, as on a computer', (tester) async {
    await startApp(tester);
    await tester.tap(iconButtonWith(S.tasks.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey<String>('title')), 'Buy flowers');
    await tester.enterText(find.byKey(const ValueKey<String>('cost')), '12.5');

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(find.text('Buy flowers'), findsOneWidget);
    expect(find.text('€12.50'), findsOneWidget);
  });

  testWidgets('a wide window keeps the list at the width of the content', (tester) async {
    tester.view
      ..physicalSize = const Size(1920, 1080)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await startApp(tester);

    expect(tester.getSize(find.byType(TotalTile)).width, Theme.sizes.content);
    expect(tester.getCenter(find.byType(TotalTile)).dx, 960);
  });

  testWidgets('a form without a title shows its error and logs it', (tester) async {
    await startApp(tester);
    await tester.tap(iconButtonWith(S.tasks.add));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.add.save));
    await tester.pumpAndSettle();

    expect(find.text(S.add.emptyTitle), findsOneWidget);
    expect(Logan.logs.messagesOfCurrentRun, contains('Task form refused.'));
  });

  testWidgets('a tracked tap is captured and the router follows the screens', (tester) async {
    await startApp(tester);

    await tester.tap(iconButtonWith(S.tasks.add));
    await tester.pumpAndSettle();

    final tap = currentInteractions().whereType<TapInteraction>().single;
    expect(tap.target.label, 'add_task');
    final visits = Analytika.screens.visits(Analytika.sessions.currentId!).value;
    expect(visits, hasLength(2));
    expect(visits.last.arrival, ScreenArrival.push);
  });

  testWidgets('a done task leaves the list once the done tasks are hidden', (tester) async {
    await startApp(tester);
    await addTaskThroughForm(tester: tester, title: 'Buy bread', cost: '2.50');
    await tester.tap(find.widgetWithText(Pressable, 'Buy bread'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(find.text('Buy bread'), findsNothing);
    expect(find.text(S.tasks.empty), findsOneWidget);
    expect(find.text('${S.tasks.openTotal}: €0.00'), findsOneWidget);
  });

  testWidgets('a task removed with its bin leaves the list and the total', (tester) async {
    await startApp(tester);
    await addTaskThroughForm(tester: tester, title: 'Buy bread', cost: '2.50');

    await tester.tap(find.byType(Bounceable));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(find.text('Buy bread'), findsNothing);
    expect(find.text(S.tasks.empty), findsOneWidget);
    expect(find.text('${S.tasks.openTotal}: €0.00'), findsOneWidget);
  });

  testWidgets('the task goes with the first sync once online, and a sync from the settings finds nothing left', (
    tester,
  ) async {
    await startApp(tester);
    Daemon.instance.debugNetwork(DeviceNetwork.testWifi);
    await addTaskThroughForm(tester: tester, title: 'Buy bread', cost: '2.50');
    await tester.tap(iconButtonWith(S.common.settings));
    await tester.runAsync(() => Future<void>.delayed(_serverAnswer));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.settings.syncNow));
    await tester.runAsync(() => Future<void>.delayed(_serverAnswer));
    await tester.pumpAndSettle();

    expect(Logan.logs.messagesOfCurrentRun, contains('Task 1 pushed, revision 1.'));
    expect(find.text('${S.settings.sent}: 0'), findsOneWidget);
    expect(find.textContaining(S.settings.lastSynced), findsOneWidget);
    expect(Logan.logs.messagesOfCurrentRun, contains('Sync asked from the settings.'));
  });

  testWidgets('an offline sync from the settings asks to try again later', (tester) async {
    await startApp(tester);
    Daemon.instance.debugNetwork(offline);
    await tester.tap(iconButtonWith(S.common.settings));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.settings.syncNow));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(find.text(S.settings.offline), findsOneWidget);
    expect(find.text(S.settings.neverSynced), findsOneWidget);
  });

  testWidgets('the app shows fake services put behind the real getters', (tester) async {
    Services.register<TaskService>(service: TaskBoard(<Task>[taskNamed(title: 'Water the plants', id: 1)]).service);
    Services.register<SyncService>(service: SyncDesk(const SyncSkipped(SyncSkipReason.offline)).service);
    addTearDown(Services.reset);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Water the plants'), findsOneWidget);
  });

  testWidgets('reset forgets the services and stops the logs and the analytics', (tester) async {
    await startApp(tester);
    await tester.pumpWidget(const SizedBox());

    await tester.runAsync(FiberServices.reset);

    expect(FiberServices.isInitialized.value, isFalse);
    expect(() => Services.tasks.task, throwsA(isA<Error>()));
    expect(Logan.isInitialized.value, isFalse);
    expect(Analytika.isInitialized.value, isFalse);
  });

  testWidgets('the app starts on fakes without the services', (tester) async {
    Services.register<TaskService>(service: TaskBoard().service);
    Services.register<SyncService>(service: SyncDesk(const SyncSkipped(SyncSkipReason.offline)).service);
    addTearDown(Services.reset);

    await tester.pumpApp(buildApp());
    await tester.pumpAndSettle();

    expect(FiberServices.isInitialized.value, isFalse);
    expect(Analytika.isInitialized.value, isFalse);
    expect(AnalytikaApp.isRunning.value, isTrue);
    expect(find.text(S.tasks.empty), findsOneWidget);
  });
}
