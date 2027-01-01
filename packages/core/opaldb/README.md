<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_opaldb</h1>

<p align="center">
  <strong>A local-first database for Dart: plain classes kept in a tree of files that git can share.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_opaldb"><img src="https://img.shields.io/pub/v/fiber_opaldb.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_opaldb/score"><img src="https://img.shields.io/pub/points/fiber_opaldb" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/core/opaldb/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_opaldb/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/core/opaldb/example/main.dart">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/core/opaldb/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

You describe the model with plain classes, `build_runner` writes the code that reads and saves it, and the data lives in a folder of files. This package is the API, the types, the builder and the native engine, prebuilt for every target. It runs on the Dart VM and in Flutter apps, not in a browser.

> `fiber_opaldb` is part of [Fiber](https://github.com/d-fiber/fiber). It replaces `fiber_opaldb_dart`, which stops at 3.2.1: the [changelog](https://github.com/d-fiber/fiber/blob/main/packages/core/opaldb/CHANGELOG.md#400) says how to move.

## Features

- **Typed models.** Fields such as `StringOdb`, `ListOdb` and `MapOdb` on plain classes, with queries typed by those fields, so a typo or a value of the wrong type does not compile.
- **One journal per writer.** Saving one book of a million writes that book alone, and a crash or a pull sees a transaction whole or not at all.
- **Shared through git.** Several people share the folder through git with no conflict to solve: the journals of every writer merge.
- **Readable and sealed.** XML is the readable form of a model, values can be sealed with a key, and files such as images are stored once under their SHA-256.
- **One file if you prefer.** A tree can also live in one file of checksummed lines that git merges with `merge=union`.
- **Nothing else to install.** The engine comes compiled for macOS, Linux and Windows on x64 and arm64, iOS and its simulators, and Android, each checked by its SHA-256 before the build hook hands it to Dart. No Rust, no C compiler.

## Installation

```sh
dart pub add fiber_opaldb dev:build_runner
```

`dart run`, `dart test`, `dart build` and Flutter run its build hook, which hands the engine of the target to the build. An app supports iOS 15 or Android API 24 or later.

## Quick start

```dart
import 'package:fiber_opaldb/fiber_opaldb.dart';

import 'shop.g.dart';

export 'shop.g.dart';

final class Book {
  final title = StringOdb();

  final authors = ListOdb<String>();
}

@OpalDB()
abstract interface class Shop {
  /// Builds the tree at its folder, and hands it over ready.
  static const initialize = $Shop.initialize;

  FilesOdb<Book> get books;
}
```

`dart run build_runner build` writes `shop.g.dart`. Then:

```dart
final shop = await Shop.initialize(path: 'shop.db');
if (!shop.isExists.value) await shop.create();
await shop.books.key('drift').save(Book()..title.set('Drift')..authors.add('Ray'));

final byRay = shop.books.where((book) => book.authors.contains('Ray')).keys;
await shop.dispose();
```

`books` holds one file per book: `books.key('drift')` is one of them, to read with `get`, follow with `stream` and write with `save` or `update`; `books.all` and `books.keys([...])` select several, to read with `get`, follow with `stream` or delete with `delete`; `where`, `orderBy` and `limit` query them. The [example](https://github.com/d-fiber/fiber/blob/main/packages/core/opaldb/example/main.dart) keeps a library of books, members and sealed loans.

A folder per key, each with a tree of its own, is declared by a getter `FoldersOdb<Member> get members`, reached with `members.key('ana')`, listed with `members.all.get()` and removed with `members.keys(['ana']).delete()`, or by a method `Member member(String key)`. Both keep the folders at `members/<key>/`, so a tree moves from one form to the other with no migration.

A tree kept in one file, `Shop.initialize(path: 'shop.forge', storage: const OdbStorage.file())`, needs the line `/shop.forge merge=union text eol=lf` in the `.gitattributes` beside it. In a git work tree every write checks it and puts it back if it went missing, so you commit it with the file. `await OdbTreeFile.delete('shop.forge')` removes the file with that line and the state the clone keeps of it, once every tree on it is disposed.

The builder writes the import of `package:fiber_opaldb/fiber_opaldb.dart` into the generated code. Its option `library` names another library that exports this API.

## Documentation

- [API reference](https://pub.dev/documentation/fiber_opaldb/latest/) for every class and option.
- [Guide](https://github.com/d-fiber/fiber/blob/main/packages/core/opaldb/doc/guide.md) for trees, git, repairs and the engine.
- [Example](https://github.com/d-fiber/fiber/blob/main/packages/core/opaldb/example/main.dart) for a whole tree, from its creation to its XML.
- [Changelog](https://github.com/d-fiber/fiber/blob/main/packages/core/opaldb/CHANGELOG.md) for the changes of each version.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/core/opaldb/LICENSE).
