<h1 align="center">fiber_opaldb</h1>

<p align="center">
  <strong>opaldb for the projects of the Fiber team: the API and its native engine in one dependency.</strong>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
  <img src="https://img.shields.io/badge/access-Fiber%20team-informational.svg" alt="Private to the Fiber team">
</p>

<p align="center">
  <a href="doc/guide.md">Guide</a> |
  <a href="#getting-started">Install</a> |
  <a href="CHANGELOG.md">Changelog</a>
</p>

A local-first database for Dart and Flutter: plain classes kept in a tree of files merged from per-writer journals, read and written by code that `build_runner` generates. A project adds this package alone. It needs no Rust and no C compiler.

## What it gives you

- **The whole API.** It exports [`fiber_opaldb_dart`](https://github.com/d-fiber/fiber_opaldb_dart), and its builder writes generated code that imports `package:fiber_opaldb/fiber_opaldb.dart`.
- **The engine for 12 targets.** The libraries for macOS, Linux, Windows, iOS and Android are committed, each checked by its SHA-256 before the build hook hands it to Dart.
- **A hook that never compiles.** Flutter bundles the library into the app. Only engine developers build from source, with `source_build: true`.
- **Tools for a tree.** `dart run fiber_opaldb:repair` repairs a tree, and `dart run fiber_opaldb:sweep` removes the assets no branch names.

## Getting started

```yaml
dependencies:
  fiber_opaldb:
    git:
      url: git@github.com:d-fiber/fiber_opaldb.git
      ref: fiber_opaldb-v3.0.0

dev_dependencies:
  build_runner: ^2.17.2
```

```dart
import 'package:fiber_opaldb/fiber_opaldb.dart';

import 'shop.g.dart';

export 'shop.g.dart';

final class Book {
  final title = StringOdb();
}

@OpalDB()
abstract interface class Shop {
  /// Builds the tree at its folder, and hands it over ready.
  static const initialize = $Shop.initialize;

  FilesOdb<Book> get books;
}
```

`dart run build_runner build` writes `shop.g.dart`. The [guide](doc/guide.md) covers queries, transactions, sharing with git and the one-file form.

### Supported targets

| System | Architectures |
| --- | --- |
| macOS | arm64, x64 |
| Linux (glibc 2.28 or later: Debian 10, Ubuntu 20.04, RHEL 8 and later) | x64, arm64 |
| Windows | x64, arm64 |
| iOS 15 or later | arm64 (iPhone), arm64 and x64 (simulator) |
| Android 7.0 (API 24) or later | arm64-v8a, armeabi-v7a, x86_64 |

## In this repository

| Folder | What it holds |
| --- | --- |
| `lib/` | The library that exports the API, and the builder |
| `hook/` | The build hook that checks and hands over the library of the target |
| `native/prebuilt/` | The 12 libraries, each with a `manifest.json`: SHA-256, digest of the sources, commit of the core |
| `bin/` | `repair` and `sweep` |
| `doc/` | The guide |
| `example/` | A library of books with a sealed value, and a design file two designers change at once |
| `tool/` | `dev_setup.sh`, `prebuilt_check.dart` and `sdk_suite.dart` |

## The family

| Repository | What it does |
| --- | --- |
| [`fiber_opaldb_dart`](https://github.com/d-fiber/fiber_opaldb_dart) | The public API, the types and the builder |
| the private engine repository | The Rust engine, and the tool that builds the 12 targets and delivers them here |
| `fiber_opaldb` | This package: the API with its engine, for the team |

`tool/dev_setup.sh` clones the three side by side, this package in `native/`, `fiber_opaldb_dart` in `dart/` and the engine repository in `core/`, and points this package at `../dart`. `dart test` tests the hook and the libraries. `dart run tool/sdk_suite.dart` runs every test of `fiber_opaldb_dart` on the native engine. `dart run tool/prebuilt_check.dart` checks the libraries, against the sources of `../core` when it is there.

## Contributing

The changes are in [CHANGELOG.md](CHANGELOG.md). Security reports follow [SECURITY.md](SECURITY.md).

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](LICENSE).
