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

import 'package:fiber_app_services/fiber_app_services.dart';
import 'package:fiber_app_services/testing.dart';
import 'package:services/services.dart';
import 'package:services/src/storage/storage_service.dart';

import '../support/services_bed.dart';

void main() {
  test('nothing is kept from the network at the first launch', () async {
    // Act
    await startServices();

    // Assert
    expect(Services.storage.storage.usage.value.every((usage) => usage.bytes == 0), isTrue);
    expect(Services.storage.storage.mediaBudgetBytes.value, 100 * 1024 * 1024);
  });

  test('clearing a kind deletes its media, logs and records it', () async {
    // Arrange
    await startServices();

    // Act
    await Services.storage.storage.clear(MediaKind.image);

    // Assert
    expect(Services.analytika.storage.cleared.sent.single.kind, MediaKind.image);
    expect(Logan.logs.messagesOfCurrentRun.any((message) => message.startsWith('The image kept')), isTrue);
  });

  test('the budget of the media stays within its bounds', () async {
    // Arrange
    final preferences = MemoryPreferencesStorage();
    await startServices(preferences: preferences);

    // Act
    await Services.storage.storage.setMediaBudgetBytes(1);

    // Assert
    expect(Services.storage.storage.mediaBudgetBytes.value, 10 * 1024 * 1024);
  });

  test('the age of the media is kept between two launches', () async {
    // Arrange
    final preferences = MemoryPreferencesStorage();
    await startServices(preferences: preferences);

    // Act
    await Services.storage.storage.setMediaMaxAge(const Duration(days: 3));

    // Assert
    expect(Services.storage.storage.mediaMaxAge.value, const Duration(days: 3));
    expect(preferences.values['media_max_age'], isNotNull);
  });

  test('a trim records the room it freed', () async {
    // Arrange
    await startServices();
    await Jobs.idle;

    // Act
    await Services.storage.storage.trim();

    // Assert
    expect(Services.analytika.storage.trimmed.sent.last, const StorageTrimmedSent(freedBytes: 0));
  });

  test('the media store waits for its first use, and the usage reads it then', () async {
    // Arrange
    await startServices();
    final isInitializedAtStart = NetworkMediaStore.isInitialized.value;

    // Act
    final usage = Services.storage.storage.usage;
    final isInitializedOnRead = await NetworkMediaStore.isInitialized.stream.firstWhere(
      (isInitialized) => isInitialized,
    );

    // Assert
    expect(isInitializedAtStart, isFalse);
    expect(isInitializedOnRead, isTrue);
    expect(usage.value.every((kind) => kind.bytes == 0), isTrue);
  });

  test('the trim job leaves the store closed while nothing reads the media', () async {
    // Arrange
    await startServices();

    // Act
    await Services.storage.storage.trimWhenUsed();

    // Assert
    expect(NetworkMediaStore.isInitialized.value, isFalse);
    expect(Logan.logs.messagesOfCurrentRun, contains('The media store is not in use yet: nothing to trim.'));
  });
}
