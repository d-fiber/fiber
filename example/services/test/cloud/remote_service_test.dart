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

import 'package:fiber_app_services/testing.dart';
import 'package:services/models/cloud/remote_answer.dart';
import 'package:services/services.dart';
import 'package:services/src/cloud/remote_service.dart';

import '../support/services_bed.dart';

final TaskSnapshot _bread = TaskSnapshot(title: 'Buy bread', cost: bread, createdAt: DateTime.utc(2026, 12));

void main() {
  test('a push with the token of the device is accepted once per idempotency key', () async {
    // Arrange
    await startServices();
    final remote = RemoteServiceImpl();
    final token = await remote.register();

    // Act
    final first = await remote.push(task: _bread, token: token, idempotencyKey: 'a');
    final again = await remote.push(task: _bread, token: token, idempotencyKey: 'a');

    // Assert
    expect(first, isA<RemoteAccepted>());
    expect((again as RemoteAccepted).revision, (first as RemoteAccepted).revision);
  });

  test('a push with another token is refused as unauthorized', () async {
    // Arrange
    await startServices();
    final remote = RemoteServiceImpl();
    await remote.register();

    // Act
    final answer = await remote.push(task: _bread, token: 'stale', idempotencyKey: 'a');

    // Assert
    expect((answer as RemoteRejected).reason, RemoteRejection.unauthorized);
  });

  test('a busy server asks to retry later every few requests', () async {
    // Arrange
    await startServices();
    final remote = RemoteServiceImpl();
    final token = await remote.register();

    // Act
    final answers = <RemoteAnswer>[
      for (final key in <String>['a', 'b', 'c']) await remote.push(task: _bread, token: token, idempotencyKey: key),
    ];

    // Assert
    expect(answers.last, isA<RemoteRetryLater>());
  });

  test('an answer of a newer server reads as unknown', () {
    // Act
    final answer = RemoteAnswer.fromJson(<String, Object?>{'status': 'moved'});

    // Assert
    expect((answer as RemoteUnknown).status, 'moved');
  });
}
