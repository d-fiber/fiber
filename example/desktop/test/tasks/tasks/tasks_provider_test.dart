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

import 'package:desktop_app/src/features/tasks/tasks/tasks_provider.dart';
import 'package:fiber_app/desktop.dart';
import 'package:fiber_app/testing.dart';
import 'package:services/services.dart';

import '../../support/fake_services.dart';
import '../../support/task_board.dart';

void main() {
  setUp(resetProviderStats);

  notifierTest<TasksProvider>(
    'the provider starts on the tasks of the service',
    build: () => withFakes(
      tasks: TaskBoard(<Task>[taskNamed(title: 'Buy bread', id: 1)]),
      build: TasksProvider.new,
    ),
    expectNotifies: 0,
    verify: (provider) {
      expect(provider.state.visibleTasks.single.title, 'Buy bread');
      expect(provider.state.openTotal, const Money.minor(minorUnits: 250, currency: Currency.eur));
      expect(provider.state.isOverBudget, isFalse);
      expect(provider.state.isSearching, isFalse);
      expect(provider.state.lastTrashed, isNull);
    },
  );

  final board = TaskBoard();
  notifierTest<TasksProvider>(
    'a new task in the service notifies with the new total',
    build: () => withFakes(tasks: board, build: TasksProvider.new),
    act: (_) async {
      board.tasks.value = <Task>[
        taskNamed(
          title: 'Buy flowers',
          id: 1,
          cost: const Cost(minorUnits: 1200, currencyCode: 'EUR'),
        ),
      ];
      await pumpEventQueue();
    },
    expectNotifies: 2,
    verify: (provider) => expect(provider.state.openTotal, const Money.minor(minorUnits: 1200, currency: Currency.eur)),
  );

  final hiding = TaskBoard(<Task>[
    taskNamed(title: 'Buy bread', id: 1, isDone: true),
    taskNamed(title: 'Buy flowers', id: 2),
  ]);
  notifierTest<TasksProvider>(
    'hiding the done tasks asks the service',
    build: () => withFakes(tasks: hiding, build: TasksProvider.new),
    act: (provider) async {
      await provider.setDoneShown(false);
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) {
      expect(provider.state.isDoneShown, isFalse);
      expect(hiding.isDoneShown.value, isFalse);
    },
  );

  final overBudget = TaskBoard(<Task>[
    taskNamed(
      title: 'Buy a bike',
      id: 1,
      cost: const Cost(minorUnits: 30000, currencyCode: 'EUR'),
    ),
  ]);
  notifierTest<TasksProvider>(
    'the service tells when the open tasks go over the budget',
    build: () => withFakes(tasks: overBudget, build: TasksProvider.new),
    expectNotifies: 0,
    verify: (provider) => expect(provider.state.isOverBudget, isTrue),
  );

  final same = TaskBoard(<Task>[taskNamed(title: 'Buy bread', id: 1)]);
  notifierTest<TasksProvider>(
    'the same tasks read again do not notify',
    build: () => withFakes(tasks: same, build: TasksProvider.new),
    act: (_) async {
      same.tasks.value = <Task>[taskNamed(title: 'Buy bread', id: 1)];
      await pumpEventQueue();
    },
    expectNotifies: 0,
  );

  final searched = TaskBoard(<Task>[taskNamed(title: 'Buy bread', id: 1), taskNamed(title: 'Call grandma', id: 2)]);
  notifierTest<TasksProvider>(
    'a search keeps the tasks found and remembers the text',
    build: () => withFakes(tasks: searched, build: TasksProvider.new),
    act: (provider) async {
      provider.search('  bread ');
      await pumpEventQueue();
    },
    expectNotifies: 2,
    verify: (provider) {
      expect(provider.state.isSearching, isTrue);
      expect(provider.state.query, 'bread');
      expect(provider.state.visibleTasks.map((task) => task.title), <String>['Buy bread']);
      expect(provider.state.recentSearches, <String>['bread']);
    },
  );

  notifierTest<TasksProvider>(
    'clearing the search lists every task again',
    build: () => withFakes(
      tasks: TaskBoard(<Task>[taskNamed(title: 'Buy bread', id: 1), taskNamed(title: 'Call grandma', id: 2)]),
      build: TasksProvider.new,
    ),
    act: (provider) async {
      provider
        ..search('bread')
        ..clearSearch();
      await pumpEventQueue();
    },
    verify: (provider) {
      expect(provider.state.isSearching, isFalse);
      expect(provider.state.visibleTasks, hasLength(2));
      expect(provider.searchController.text, isEmpty);
    },
  );

  notifierTest<TasksProvider>(
    'a blank search is no search',
    build: () => withFakes(tasks: TaskBoard(), build: TasksProvider.new),
    act: (provider) async => provider.search('   '),
    expectNotifies: 0,
    verify: (provider) => expect(provider.state.isSearching, isFalse),
  );

  notifierTest<TasksProvider>(
    'a recent search fills the field and searches again',
    build: () => withFakes(
      tasks: TaskBoard(<Task>[taskNamed(title: 'Buy bread', id: 1)]),
      build: TasksProvider.new,
    ),
    act: (provider) async => provider.searchRecent('bread'),
    verify: (provider) {
      expect(provider.searchController.text, 'bread');
      expect(provider.state.visibleTasks.single.title, 'Buy bread');
    },
  );

  notifierTest<TasksProvider>(
    'a project keeps its tasks only',
    build: () => withFakes(
      tasks: TaskBoard(<Task>[
        taskNamed(title: 'Buy bread', id: 1, projectId: const ProjectId(2)),
        taskNamed(title: 'Call grandma', id: 2),
      ]),
      build: TasksProvider.new,
    ),
    act: (provider) async {
      provider
        ..filterProject(const ProjectId(2))
        ..filterProject(const ProjectId(2));
    },
    expectNotifies: 1,
    verify: (provider) => expect(provider.state.visibleTasks.map((task) => task.title), <String>['Buy bread']),
  );

  final trashing = TaskBoard(<Task>[taskNamed(title: 'Buy bread', id: 1)]);
  notifierTest<TasksProvider>(
    'a trashed task can be taken back with undo',
    build: () => withFakes(tasks: trashing, build: TasksProvider.new),
    act: (provider) async {
      await provider.remove(provider.state.visibleTasks.single);
      await pumpEventQueue();
      expect(provider.state.lastTrashed?.title, 'Buy bread');
      await provider.undo();
      await pumpEventQueue();
    },
    verify: (provider) {
      expect(provider.state.lastTrashed, isNull);
      expect(provider.state.visibleTasks.single.title, 'Buy bread');
    },
  );

  final sorted = TaskBoard();
  notifierTest<TasksProvider>(
    'a new order goes to the service',
    build: () => withFakes(tasks: sorted, build: TasksProvider.new),
    act: (provider) async {
      await provider.setSort(TaskSort.dueFirst);
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) => expect(provider.state.sort, TaskSort.dueFirst),
  );

  final recent = TaskBoard()..recentSearches.value = <String>['bread'];
  notifierTest<TasksProvider>(
    'clearing the recent searches empties them',
    build: () => withFakes(tasks: recent, build: TasksProvider.new),
    act: (provider) async {
      await provider.clearRecentSearches();
      await pumpEventQueue();
    },
    expectNotifies: 1,
    verify: (provider) => expect(provider.state.recentSearches, isEmpty),
  );
}
