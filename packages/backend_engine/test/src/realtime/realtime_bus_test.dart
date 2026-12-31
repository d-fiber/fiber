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

import 'dart:async';

import 'package:fiber_backend_engine/fiber_backend_engine.dart';
import 'package:test/test.dart';

void main() {
  late RealtimeBus bus;

  setUp(() async {
    bus = await RealtimeBus.initializeMemory();
  });

  tearDown(RealtimeBus.disposeCurrent);

  test('sends an event to the clients that follow its topic, and to them only', () async {
    // Arrange
    final todo = Topic(name: 'todo', key: '7');
    final other = Topic(name: 'todo', key: '8');
    final followed = bus.events([todo]).first;
    final elsewhere = <RealtimeEvent>[];
    final subscription = bus.events([other]).listen(elsewhere.add);

    // Act
    await bus.publish(todo, {'done': true});
    final event = await followed.timeout(const Duration(seconds: 5));
    await subscription.cancel();

    // Assert
    expect(event.topicId, todo.id);
    expect(event.data, '{"done":true}');
    expect(elsewhere, isEmpty);
  });

  test('refuses an event over the largest size once encoded', () {
    // Arrange
    final topic = Topic(name: 'todo');
    final payload = '"${'x' * RealtimeBus.maxEventBytes}"';

    // Act
    Future<void> send() => bus.publishEncoded(topic: topic, payload: payload);

    // Assert
    expect(send, throwsArgumentError);
  });

  test('stops following a topic once its last client leaves', () async {
    // Arrange
    final subscription = bus.events([Topic(name: 'todo', key: '1')]).listen((_) {});
    final whileFollowed = bus.followedTopics;

    // Act
    await subscription.cancel();

    // Assert
    expect(whileFollowed, 1);
    expect(bus.followedTopics, 0);
    expect(bus.follows('todo'), isFalse);
  });

  test('ends the streams of every client of a family, and keeps the others', () async {
    // Arrange
    final ended = Completer<void>();
    final todos = bus.events([Topic(name: 'todo', key: '1')]).listen((_) {}, onDone: ended.complete);
    final notes = bus.events([Topic(name: 'note')]).listen((_) {});

    // Act
    bus.endFollowersOf('todo');
    await ended.future.timeout(const Duration(seconds: 5));

    // Assert
    expect(bus.follows('todo'), isFalse);
    expect(bus.follows('note'), isTrue);
    await notes.cancel();
    await todos.cancel();
  });

  test('replays the events of a kept family after the one a client saw last', () async {
    // Arrange
    RealtimeBus.keepFor(name: 'chat', keep: const Duration(minutes: 5));
    addTearDown(() => RealtimeBus.keepFor(name: 'chat', keep: Duration.zero));
    final topic = Topic(name: 'chat', key: 'room');
    final first = bus.events([topic]).first;
    await bus.publish(topic, 'hello');
    final seen = await first.timeout(const Duration(seconds: 5));
    await bus.publish(topic, 'again');

    // Act
    final kept = await bus.replay(family: 'chat', after: seen.id!);

    // Assert
    expect(RealtimeBus.keptFor('chat'), const Duration(minutes: 5));
    expect(kept.events.map((event) => event.data), ['"again"']);
  });

  test('replays nothing of a family it does not keep', () async {
    // Act
    final kept = await bus.replay(family: 'unkept', after: '1-0');

    // Assert
    expect(kept.events, isEmpty);
    expect(kept.isComplete, isFalse);
  });

  test('runs the preparation of each family followed, once per family', () async {
    // Arrange
    var prepared = 0;
    RealtimeBus.prepareWith('board', () async => prepared++);

    // Act
    await bus.prepare([Topic(name: 'board', key: 'a'), Topic(name: 'board', key: 'b')]);

    // Assert
    expect(prepared, 1);
  });

  test('turns a preparation that fails into a refusal the route answers with a 503', () {
    // Arrange
    RealtimeBus.prepareWith('broken', () async => throw StateError('down'));

    // Act
    Future<void> prepare() => bus.prepare([Topic(name: 'broken')]);

    // Assert
    expect(prepare, throwsA(isA<Refusal>()));
  });

  test('is the bus of the process until it is disposed of', () async {
    // Arrange
    RealtimeBus.current = bus;
    final isCurrent = identical(RealtimeBus.current, bus);
    final isInitialized = RealtimeBus.isInitialized.value;

    // Act
    await RealtimeBus.disposeCurrent();

    // Assert
    expect(isCurrent, isTrue);
    expect(isInitialized, isTrue);
    expect(RealtimeBus.isInitialized.value, isFalse);
    expect(() => RealtimeBus.current, throwsA(isA<Error>()));
  });
}
