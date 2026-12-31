<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_parity</h1>

<p align="center">
  <strong>Value equality for immutable Dart classes, without code generation.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_parity"><img src="https://img.shields.io/pub/v/fiber_parity.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_parity/score"><img src="https://img.shields.io/pub/points/fiber_parity" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/core/parity/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_parity/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/core/parity/example/bin/main.dart">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/core/parity/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

A class mixes in `Parity` and names its fields in `props`. It then gets an `==` that compares those fields, a `hashCode` that agrees with it, and a `toString` that names each field. It is pure Dart and works on every platform.

> `fiber_parity` is part of [Fiber](https://github.com/d-fiber/fiber). A Fiber app gets it through `fiber_app` and `fiber_app_services` and does not declare it.

## Features

- **No build step.** The fields are named in one method: no generated file, no `build_runner`, and `const` constructors keep working.
- **Deep by default.** Lists compare element by element, sets and maps in any order, at any depth, and a list never equals a set. A list equals any other iterable of the same elements in order, such as a `Queue`; a lazy iterable runs again at each comparison, so give a field a `List`.
- **Predictable numbers.** `double.nan` equals itself and `0.0` equals `-0.0` on every platform, so a value that holds a NaN stays found in a `Set`.
- **Safe with loops and depth.** A value that holds itself through a list or a map stops at the loop, and a value nested a hundred thousand levels deep compares, hashes and prints, without overflowing the stack.
- **Readable output.** `toString` names each field, as `Point(x: 1, y: 2)`, in debug and in release. A text is quoted with its quotes, backslashes, line breaks and control characters escaped, as `Note(text: 'it\'s\nnew')`, so it stays on one line and never reads as another field.

## Installation

```sh
dart pub add fiber_parity
```

## Quick start

```dart
import 'package:fiber_parity/fiber_parity.dart';

final class Task with Parity {
  final String id;
  final List<String> tags;

  const Task({required this.id, this.tags = const []});

  @override
  void props(ParityProps props) => props
    ..value(name: 'id', value: id)
    ..value(name: 'tags', value: tags);
}

void main() {
  final a = Task(id: '1', tags: ['home']);
  final b = Task(id: '1', tags: ['home']);
  print(a == b); // true: the lists are compared by their contents
  print(a); // Task(id: '1', tags: ['home'])
}
```

A field left out of `props` on purpose is marked `@ParityIgnore()`, and a subclass that adds fields calls `super.props(props)` first.

## Documentation

- [API reference](https://pub.dev/documentation/fiber_parity/latest/) for `Parity`, `ParityProps`, `ParityIgnore` and `DeepEquality`.
- [Example](https://github.com/d-fiber/fiber/blob/main/packages/core/parity/example/bin/main.dart) for every case in one program: nested lists, subclasses, ignored fields and loops.
- [Changelog](https://github.com/d-fiber/fiber/blob/main/packages/core/parity/CHANGELOG.md) for the changes of each version.

## Testing

`dart test` runs the suite on the VM, and `dart test --platform chrome` on the web. A long seeded fuzz of `==` against `hashCode`, tagged `fuzz`, is skipped by default; run it with:

```sh
dart test --run-skipped --tags fuzz
```

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/core/parity/LICENSE).
