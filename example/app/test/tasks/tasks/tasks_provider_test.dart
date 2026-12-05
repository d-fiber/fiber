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

import 'package:app/src/features/tasks/tasks/tasks_provider.dart';
import 'package:fiber_app/fiber_app.dart';
import 'package:fiber_app/testing.dart';
import 'package:services/services.dart';

import '../../support/fake_services.dart';
import '../../support/fake_task_service.dart';

void main() {
  setUp(resetProviderStats);

  notifierTest<TasksProvider>(
    'the provider starts on the tasks of the service',
    build: () => withFakes(
      tasks: FakeTaskService(<Task>[taskNamed(title: 'Buy bread', id: 1)]),
      build: TasksProvider.new,
    ),
    expectNotifies: 0,
    verify: (provider) {
      expect(provider.state.visibleTasks.single.title, 'Buy bread');
      expect(
        provider.state.openTotal,
        const Money.minor(minorUnits: 250, currency: Currency.eur),
      );
      expect(provider.state.isOverBudget, isFalse);
    },
  );

  final service = FakeTaskService();
  notifierTest<TasksProvider>(
    'a new task in the service notifies once with the new total',
    build: () => withFakes(tasks: service, build: TasksProvider.new),
    act: (_) async {
      await service.add(
        title: 'Buy flowers',
        cost: const Money.minor(minorUnits: 1200, currency: Currency.eur),
      );
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) => expect(
      provider.state.openTotal,
      const Money.minor(minorUnits: 1200, currency: Currency.eur),
    ),
  );

  final hiding = FakeTaskService(<Task>[
    taskNamed(title: 'Buy bread', id: 1, isDone: true),
    taskNamed(title: 'Buy flowers', id: 2),
  ]);
  notifierTest<TasksProvider>(
    'hiding the done tasks keeps the open ones only',
    build: () => withFakes(tasks: hiding, build: TasksProvider.new),
    act: (provider) async {
      await provider.setShowDone(false);
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) => expect(
      provider.state.visibleTasks.map((task) => task.title),
      <String>['Buy flowers'],
    ),
  );

  final overBudget = FakeTaskService(<Task>[
    taskNamed(
      title: 'Buy a bike',
      id: 1,
      cost: const Money.minor(minorUnits: 30000, currency: Currency.eur),
    ),
  ]);
  notifierTest<TasksProvider>(
    'open tasks above the budget are over budget',
    build: () => withFakes(tasks: overBudget, build: TasksProvider.new),
    expectNotifies: 0,
    verify: (provider) => expect(provider.state.isOverBudget, isTrue),
  );

  final raised = FakeTaskService(<Task>[
    taskNamed(
      title: 'Buy a bike',
      id: 1,
      cost: const Money.minor(minorUnits: 30000, currency: Currency.eur),
    ),
  ]);
  notifierTest<TasksProvider>(
    'a raised budget notifies once and ends the overrun',
    build: () => withFakes(tasks: raised, build: TasksProvider.new),
    act: (_) async {
      raised.storedBudget.value = const Money.minor(
        minorUnits: 50000,
        currency: Currency.eur,
      );
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) => expect(provider.state.isOverBudget, isFalse),
  );

  final same = FakeTaskService(<Task>[taskNamed(title: 'Buy bread', id: 1)]);
  notifierTest<TasksProvider>(
    'the same tasks read again do not notify',
    build: () => withFakes(tasks: same, build: TasksProvider.new),
    act: (_) async {
      same.storedTasks.value = <Task>[taskNamed(title: 'Buy bread', id: 1)];
      await pumpEventQueue();
    },
    expectNotifies: 0,
  );
}
