<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_observable</h1>

<p align="center">
  <strong>A value you read now and follow after, changed through methods that say what you mean.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_observable"><img src="https://img.shields.io/pub/v/fiber_observable.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_observable/score"><img src="https://img.shields.io/pub/points/fiber_observable" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/core/observable/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_observable/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/core/observable/example/bin/main.dart">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/core/observable/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

An observable holds a `value` and the `stream` of its changes. A screen reads the value to build its first frame and listens to the stream for the rest. It is pure Dart and works in any package, with or without Flutter.

> `fiber_observable` is part of [Fiber](https://github.com/d-fiber/fiber). A Fiber app gets it through `fiber_app` and `fiber_app_services` and does not declare it.

## Features

- **Changes that read as intent.** `jobs.add(job)`, `isOnline.set(true)`, `count.increment()`: each type has the methods of its kind, and nullable twins with `isSet`, `valueOr` and `clear`.
- **Quiet when nothing changed.** A change that leaves the value as it was reaches no listener, and a number stays between its `min` and `max`.
- **Collections item by item.** `ObservableList`, `ObservableMap` and `ObservableSet` are unmodifiable from the outside, group several changes with `modify`, and follow a part with `where`, or one entry of a map with `key`.
- **Derived values.** `select`, `orEmpty` and `orZero` follow a part of a value only while someone listens; `map`, `combineWith` and `Combined.of2` to `of9` build read-only values that follow their sources until closed, and `ComputedObservable` reads a value where it lives, once per burst of changes.
- **A flag for a setup.** A class that lives once per process follows its setup with a static `Observable<bool> isInitialized`, and a member called before it throws a `NotInitializedError` that says to await `<Class>.initialize()` first.
- **Read-only by contract.** `observable()` hands out an `Observable<T>` that can be read and followed, never changed.

## Installation

```sh
dart pub add fiber_observable
```

## Quick start

```dart
import 'package:fiber_observable/fiber_observable.dart';

final class CartService {
  final ObservableList<String> _items = ObservableList();

  Observable<List<String>> get items => _items.observable();

  void add(String item) => _items.add(item);
}

Future<void> main() async {
  final cart = CartService();
  print(cart.items.value); // []
  cart.items.stream.listen(print); // [], then [Coffee]
  cart.add('Coffee');
  await Future<void>.delayed(Duration.zero);
}
```

Listeners hear about a change at the next microtask, and the items of a collection must be immutable for their changes to be seen.

## A class with a setup

A class that lives once per process keeps its lifecycle in statics: `initialize`, `isInitialized` and `dispose` belong to the class, never to an instance built first.

```dart
final class Database {
  static final ObservableBoolean _isInitialized = ObservableBoolean();

  static Observable<bool> get isInitialized => _isInitialized.observable();

  static Future<void> initialize({required String path}) async {
    await _connect(path);
    _isInitialized.set(true);
  }

  static Lease lease() {
    if (_isInitialized.isFalse) throw NotInitializedError(name: 'Database');
    return _leaseNext();
  }
}

await Database.initialize(path: 'app.db');
```

A class with several instances has no public constructor: a static `initialize` gives an instance that is ready to use, and `dispose` ends it.

```dart
final scoreboard = await Scoreboard.initialize({'Ana': 3});
scoreboard.add(player: 'Ana', points: 2);
await scoreboard.dispose();
scoreboard.isDisposed; // true
```

## Documentation

- [API reference](https://pub.dev/documentation/fiber_observable/latest/) for every observable, its methods and its errors.
- [Example](https://github.com/d-fiber/fiber/blob/main/packages/core/observable/example/bin/main.dart) for every kind of observable in one program.
- [Changelog](https://github.com/d-fiber/fiber/blob/main/packages/core/observable/CHANGELOG.md) for the changes of each version.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/core/observable/LICENSE).
