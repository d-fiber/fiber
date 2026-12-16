# fiber_opaldb

opaldb for the projects of the Fiber team: a local database for Dart, plain classes kept in a tree of files merged from per-writer journals, read and written by code that build_runner generates.

A project adds this package alone, in Dart or in Flutter. It exports the API of [`fiber_opaldb_dart`](https://github.com/d-fiber/fiber_opaldb_dart) and provides the native engine that API calls, built by the private engine repository and committed here for every target, so a project needs no Rust and no C compiler.

```yaml
dependencies:
  fiber_opaldb:
    git:
      url: git@github.com:d-fiber/fiber_opaldb.git
      ref: fiber_opaldb-v1.0.0

dev_dependencies:
  build_runner: ^2.17.1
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
  factory Shop() = $Shop;

  FilesOdb<Book> get books;
}
```

`dart run build_runner build` writes `shop.g.dart`, which imports `package:fiber_opaldb/fiber_opaldb.dart`. `dart run fiber_opaldb:repair` and `dart run fiber_opaldb:sweep` repair a tree and sweep its assets. The guide is in [doc/guide.md](doc/guide.md), and the examples in `example/`: a library of books with a sealed value, and a design file changed by two designers at once.

## The engine

| System | Architectures |
| --- | --- |
| macOS | arm64, x64 |
| Linux (glibc 2.28 or later: Debian 10, Ubuntu 20.04, RHEL 8 and later) | x64, arm64 |
| Windows | x64, arm64 |
| iOS 15 or later | arm64 (iPhone), arm64 and x64 (simulator) |
| Android 7.0 (API 24) or later | arm64-v8a, armeabi-v7a, x86_64 |

The libraries live in `native/prebuilt/<target>/`, each with a `manifest.json` that records its SHA-256, the digest of the sources and the commit of the engine repository it was built from. The build hook hands Dart the library of the target it builds for once its bytes match, and refuses it otherwise; it never compiles. Flutter bundles it into the app: in a framework of its own on iOS and macOS, in `lib/<abi>/` of the APK or the bundle on Android, whose libraries are aligned on 16 KB pages.

The libraries arrive by the pull requests of `tool/bin/deliver.dart` of the engine repository. `dart run tool/prebuilt_check.dart` checks them, against the sources of `../engine` when it is there.

## Developing

`tool/dev_setup.sh` clones the three repositories side by side and points this package at the local `fiber_opaldb_dart`. `dart test` tests the hook and the libraries; `dart run tool/sdk_suite.dart` runs every test of `fiber_opaldb_dart` on the native engine, the tests tagged `engine` included. With `source_build: true` in the `user_defines` of `fiber_opaldb`, the hook builds the engine from `core_path`, `../engine` by default, for the developers of the engine.

The changes are in [CHANGELOG.md](CHANGELOG.md). Security reports follow [SECURITY.md](SECURITY.md).
