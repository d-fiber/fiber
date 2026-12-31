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

import 'dart:io';

import 'package:fiber_backend_engine/fiber_backend_engine.dart';
import 'package:fiber_backend_services/backend.dart';
import 'package:fiber_backend_services/fiber_backend_services.dart' show BucketCapability;
import 'package:fiber_backend_services/registry.dart';
import 'package:fiber_backend_services/testing.dart';

String _required(String name) => Platform.environment[name] ?? (throw StateError('$name is not set'));

void main() {
  setUp(() {
    Environment.current = Environment({
      'DATABASE_URL': _required('DATABASE_TEST_URL'),
      'VALKEY_URL': _required('VALKEY_TEST_URL'),
    });
  });

  tearDown(ServicesStartup.disposeCurrent);

  test('starts the services through what it was given, for the isolates of the server', () async {
    // Arrange
    final started = <int>[];
    final services = ProjectServerServices((isolates) async => started.add(isolates));

    // Act
    await services.start(4);

    // Assert
    expect(started, [4]);
  });

  test('starts the capabilities of a project without services, and stops them', () async {
    // Arrange
    const services = ProjectServerServices.withoutServices;

    // Act
    await services.start(1);
    final isOpenWhileStarted = Valkey.isInitialized.value && Postgres.isInitialized.value;
    await services.quiesce();
    await services.stop();

    // Assert
    expect(isOpenWhileStarted, isTrue);
    expect(Valkey.isInitialized.value, isFalse);
    expect(Postgres.isInitialized.value, isFalse);
  });

  test('proves no caller while the accounts are not initialized', () {
    // Arrange
    const services = ProjectServerServices.withoutServices;

    // Act
    final isAuthInitialized = services.isAuthInitialized;

    // Assert
    expect(isAuthInitialized, isFalse);
  });

  test('keeps the uploads in a store that resumes them', () async {
    // Arrange
    const services = ProjectServerServices.withoutServices;
    await BucketCapability.initializeWith(store: MemoryObjectStore());
    addTearDown(BucketCapability.dispose);

    // Act
    final uploads = services.uploads;

    // Assert
    expect(uploads, isA<PendingUploads>());
  });
}
