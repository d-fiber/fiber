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

import 'package:fiber_backend_engine/kit.dart';
import 'package:test/test.dart';

void main() {
  test('runs a first start without capabilities as creating the services, then marking them ready', () {
    // Arrange
    final startup = ServerStartup();

    // Act
    final start = startup.decideInitialize(isWithCapabilities: false);

    // Assert
    expect(start, isA<StartupRun>());
    final run = start as StartupRun;
    expect(run.after, isNull);
    expect(run.steps, [StartupStep.create, StartupStep.ready]);
  });

  test('initializes the capabilities first when the start brings them', () {
    // Arrange
    final startup = ServerStartup();

    // Act
    final start = startup.decideInitialize(isWithCapabilities: true) as StartupRun;

    // Assert
    expect(start.steps.first, StartupStep.initializeCapabilities);
    expect(start.steps.last, StartupStep.ready);
  });

  test('joins a start already under way rather than starting again', () {
    // Arrange
    final startup = ServerStartup();
    final first = startup.decideInitialize(isWithCapabilities: false) as StartupRun;

    // Act
    final second = startup.decideInitialize(isWithCapabilities: false);

    // Assert
    expect(second, isA<StartupJoin>());
    expect((second as StartupJoin).run, first.run);
  });

  test('lets a failed start be tried again', () {
    // Arrange
    final startup = ServerStartup();
    final first = startup.decideInitialize(isWithCapabilities: false) as StartupRun;

    // Act
    final failure = startup.failed(first.run);
    final again = startup.decideInitialize(isWithCapabilities: false);

    // Assert
    expect(failure.isCurrent, isTrue);
    expect(again, isA<StartupRun>());
    expect((again as StartupRun).run, isNot(first.run));
  });

  test('disposes of a started server in a run of its own, which then ends', () {
    // Arrange
    final startup = ServerStartup()
      ..decideInitialize(isWithCapabilities: false)
      ..mark(isReady: true);

    // Act
    final dispose = startup.decideDispose(isServer: true);

    // Assert
    expect(dispose, isA<StartupDisposeRun>());
    final run = dispose as StartupDisposeRun;
    expect(run.steps, contains(StartupStep.dispose));
    expect(startup.disposed(run.run), isTrue);
  });

  test('disposes of nothing but the capabilities when no start ran', () {
    // Arrange
    final startup = ServerStartup();

    // Act
    final dispose = startup.decideDispose(isServer: true);

    // Assert
    expect(dispose, isA<StartupDisposeAlone>());
  });
}
