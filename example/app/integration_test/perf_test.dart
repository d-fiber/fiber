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

import 'package:app/gen/app/strings.g.dart';
import 'package:app/gen/widgets/widgets.g.dart' show IconButton;
import 'package:app/main.dart' as app;
import 'package:app/src/features/tasks/tasks/widgets/task_list.dart';
import 'package:fiber_app/mobile.dart';
import 'package:fiber_app/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:services/services.dart';

const int _taskCount = 200;
const int _flings = 6;
const Offset _flingOffset = Offset(0, -900);
const double _flingSpeed = 2500;

Finder _taskList() => find.descendant(of: find.byType(TaskList), matching: find.byType(ListView));

Finder _iconButtonWith(String tooltip) =>
    find.byWidgetPredicate((widget) => widget is IconButton && widget.tooltip == tooltip);

Future<void> _startWithTasks(WidgetTester tester) async {
  await app.main();
  await tester.pumpAndSettle();
  for (var index = 0; index < _taskCount; index++) {
    Services.tasks.task.add(
      TaskDraft(
        title: 'Task $index',
        cost: Cost(minorUnits: 100 * index, currencyCode: 'EUR'),
      ),
    );
  }
  await tester.pumpAndSettle();
}

Future<void> _scroll(WidgetTester tester) async {
  for (var fling = 0; fling < _flings; fling++) {
    await tester.fling(_taskList(), _flingOffset, _flingSpeed);
    await tester.pumpAndSettle();
    await tester.fling(_taskList(), -_flingOffset, _flingSpeed);
    await tester.pumpAndSettle();
  }
}

Future<void> _visitSettings(WidgetTester tester) async {
  await tester.tap(_iconButtonWith(S.common.settings));
  await tester.pumpAndSettle();
  await tester.pageBack();
  await tester.pumpAndSettle();
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('200 tasks scroll and the settings open, traced on the device', (tester) async {
    await _startWithTasks(tester);

    await binding.traceAction(() => _scroll(tester), reportKey: 'scroll_tasks');
    await binding.traceAction(() => _visitSettings(tester), reportKey: 'open_settings');

    expect(_taskList(), findsOneWidget);
  });
}
