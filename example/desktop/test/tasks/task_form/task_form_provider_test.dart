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
import 'package:desktop_app/src/features/tasks/task_form/task_form_provider.dart';
import 'package:fiber_app/testing.dart';
import 'package:services/services.dart';

import '../../support/fake_services.dart';
import '../../support/task_board.dart';

void main() {
  setUp(resetProviderStats);

  final empty = TaskBoard();
  notifierTest<TaskFormProvider>(
    'a blank title is refused once and nothing is added',
    build: () => withFakes(tasks: empty, build: TaskFormProvider.new),
    act: (provider) async {
      provider.setTitle('   ');
      provider.submit();
      provider.submit();
    },
    expectNotifies: 1,
    verify: (provider) {
      expect(provider.state.titleError, S.taskForm.emptyTitle);
      expect(empty.addedTitles, isEmpty);
    },
  );

  notifierTest<TaskFormProvider>(
    'a title longer than the database keeps is refused',
    build: () => withFakes(tasks: TaskBoard(), build: TaskFormProvider.new),
    act: (provider) async {
      provider.setTitle('a' * 121);
      provider.submit();
    },
    verify: (provider) => expect(provider.state.titleError, S.taskForm.longTitle),
  );

  notifierTest<TaskFormProvider>(
    'a cost that is not an amount is refused',
    build: () => withFakes(tasks: TaskBoard(), build: TaskFormProvider.new),
    act: (provider) async {
      provider
        ..setTitle('Buy bread')
        ..setCost('two euros');
      provider.submit();
    },
    expectNotifies: 1,
    verify: (provider) => expect(provider.state.costError, S.taskForm.invalidCost),
  );

  notifierTest<TaskFormProvider>(
    'a negative cost is refused',
    build: () => withFakes(tasks: TaskBoard(), build: TaskFormProvider.new),
    act: (provider) async {
      provider
        ..setTitle('Buy bread')
        ..setCost('-2');
      provider.submit();
    },
    verify: (provider) => expect(provider.state.costError, S.taskForm.invalidCost),
  );

  notifierTest<TaskFormProvider>(
    'typing in the field at fault clears its error',
    build: () => withFakes(tasks: TaskBoard(), build: TaskFormProvider.new),
    act: (provider) async {
      provider.submit();
      provider.setTitle('Buy bread');
    },
    expectNotifies: 2,
    verify: (provider) => expect(provider.state.titleError, isNull),
  );

  final adding = TaskBoard();
  notifierTest<TaskFormProvider>(
    'a cost written with thousands and a comma is read as an amount',
    build: () => withFakes(tasks: adding, build: TaskFormProvider.new),
    act: (provider) async {
      provider
        ..setTitle('Buy a sofa')
        ..setCost('1 234,50');
      provider.submit();
    },
    expectNotifies: 0,
    verify: (_) => expect(adding.tasks.value.single.cost, const Cost(minorUnits: 123450, currencyCode: 'EUR')),
  );

  final editing = TaskBoard(<Task>[
    taskNamed(title: 'Buy bread', id: 1, projectId: const ProjectId(2), priority: TaskPriority.high),
  ]);
  notifierTest<TaskFormProvider>(
    'a task opened for edit fills the form and saves through edit',
    build: () => withFakes(
      tasks: editing,
      build: () => TaskFormProvider(taskId: const TaskId(1)),
    ),
    act: (provider) async {
      expect(provider.titleController.text, 'Buy bread');
      expect(provider.costController.text, '2.50');
      provider.setTitle('Buy two breads');
      provider.submit();
    },
    verify: (provider) {
      expect(provider.isEdit, isTrue);
      expect(provider.state.screenTitle, S.taskForm.editTitle);
      expect(editing.edits.single.title, 'Buy two breads');
      expect(editing.edits.single.priority, TaskPriority.high);
      expect(editing.edits.single.projectId, const ProjectId(2));
      expect(editing.addedTitles, isEmpty);
    },
  );

  final choosing = TaskBoard();
  notifierTest<TaskFormProvider>(
    'the priority, the project and the due date go with the new task',
    build: () => withFakes(tasks: choosing, build: TaskFormProvider.new),
    act: (provider) async {
      provider
        ..setTitle('Water the plants')
        ..setPriority(TaskPriority.low)
        ..setProject(const ProjectId(1))
        ..setDue(TaskDue.tomorrow);
      provider.submit();
    },
    expectNotifies: 3,
    verify: (provider) {
      expect(provider.state.due, TaskDue.tomorrow);
      expect(provider.state.dueText, isNotNull);
      expect(choosing.addedTitles, <String>['Water the plants']);
    },
  );

  notifierTest<TaskFormProvider>(
    'no due date reads as none',
    build: () => withFakes(tasks: TaskBoard(), build: TaskFormProvider.new),
    act: (provider) async {
      provider
        ..setDue(TaskDue.today)
        ..setDue(TaskDue.none);
    },
    expectNotifies: 2,
    verify: (provider) {
      expect(provider.state.due, TaskDue.none);
      expect(provider.state.dueText, isNull);
    },
  );
}
