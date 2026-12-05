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

import 'package:app/gen/strings.g.dart';
import 'package:app/src/features/tasks/add_task/add_task_provider.dart';
import 'package:fiber_app/fiber_app.dart';
import 'package:fiber_app/testing.dart';

import '../../support/fake_services.dart';
import '../../support/fake_task_service.dart';

final BuildContext _form = const SizedBox().createElement();

void main() {
  setUp(resetProviderStats);

  final empty = FakeTaskService();
  notifierTest<AddTaskProvider>(
    'a blank title is refused once and nothing is added',
    build: () => withFakes(tasks: empty, build: AddTaskProvider.new),
    act: (provider) async {
      provider.setTitle('   ');
      await provider.save(_form);
      await provider.save(_form);
    },
    expectNotifies: 1,
    verify: (provider) {
      expect(provider.state.titleError, S.add.emptyTitle);
      expect(empty.addedTitles, isEmpty);
    },
  );

  notifierTest<AddTaskProvider>(
    'a cost that is not an amount is refused',
    build: () =>
        withFakes(tasks: FakeTaskService(), build: AddTaskProvider.new),
    act: (provider) async {
      provider
        ..setTitle('Buy bread')
        ..setCost('two euros');
      await provider.save(_form);
    },
    expectNotifies: 1,
    verify: (provider) => expect(provider.state.costError, S.add.invalidCost),
  );

  notifierTest<AddTaskProvider>(
    'a negative cost is refused',
    build: () =>
        withFakes(tasks: FakeTaskService(), build: AddTaskProvider.new),
    act: (provider) async {
      provider
        ..setTitle('Buy bread')
        ..setCost('-2');
      await provider.save(_form);
    },
    verify: (provider) => expect(provider.state.costError, S.add.invalidCost),
  );

  notifierTest<AddTaskProvider>(
    'typing in the field at fault clears its error',
    build: () =>
        withFakes(tasks: FakeTaskService(), build: AddTaskProvider.new),
    act: (provider) async {
      await provider.save(_form);
      provider.setTitle('Buy bread');
    },
    expectNotifies: 2,
    verify: (provider) => expect(provider.state.titleError, isNull),
  );
}
