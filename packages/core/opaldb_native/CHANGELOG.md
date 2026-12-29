## 3.1.0

* Takes `fiber_opaldb_dart` 3.1.0, at `^3.1.0`. Every write puts back the line of a tree file in `.gitattributes`, and the `.gitignore` and `.gitattributes` of `.nodes/` and `.assets/` of a folder tree, when a checkout, a tool or a hand removed them while the tree was open, at the cost of one `stat` each when they are in place. `OdbTreeFile.delete(path)` removes a tree file with its line of `.gitattributes` and the state the clone keeps of it, and throws an `OdbDeleteRefused` while a tree on the file is open. The [CHANGELOG of `fiber_opaldb_dart` 3.1.0](https://github.com/d-fiber/fiber_opaldb_dart/blob/main/CHANGELOG.md#310) has the details.
* The guide describes both.

## 3.0.0

* Takes `fiber_opaldb_dart` 3.0.0, at `^3.0.0`, which follows the naming guide of Fiber. A tree is built by the static `initialize` of its class and handed over ready, a private key it refuses throws an `OdbKeyRefusedError`, and `FilesOdb` and `FoldersOdb` select what they work on: `key(k)` for one entry, `all` and `keys([...])` for several. The code the builder writes changes with it: a root declares `static const initialize = $Library.initialize;` in place of `factory Library() = $Library;`, and the builder refuses the old form.
  *Migration:* follow the table, then run `dart run build_runner build`. The [CHANGELOG of `fiber_opaldb_dart` 3.0.0](https://github.com/d-fiber/fiber_opaldb_dart/blob/main/CHANGELOG.md#300) lists every rename.
* The package runs fiber_lint 2.0.2 with no `ignore`, and its analysis no longer leaves `build/` out. The hook and the tools take two arguments or more by name.
* The guide and the README build a tree with `initialize` of its class and reach files and folders through `key`, `all` and `keys`.

| Before | After |
| --- | --- |
| `factory Library() = $Library;` (the root of a tree) | `static const initialize = $Library.initialize;` |
| `Library()`, then `library.initialize(path: ...)` | `await Library.initialize(path: ...)` |
| `initialize` answers `false` for a refused key | `initialize` throws `OdbKeyRefusedError` |
| `<Tree>.isInitialized` | removed: a tree exists ready |
| `files[key]`, `folders[key]` | `files.key(key)`, `folders.key(key)` |
| `files.keys`, `folders.keys` | `files.all.keys`, `folders.all.get()` |
| `files.remove(key)`, `folders.remove(key)` | `files.keys([key]).delete()`, `folders.keys([key]).delete()` |
| `FileOdb.exists` | `FileOdb.isExisting` |
| `list.addAll(entries)` | `list.append(entries)`, a `List` |
| `BoolOdb(true)` | `BoolOdb(isOn: true)` |
| `list.insert(index, entry: entry)` | `list.insert(index: index, entry: entry)` |
| `OdbTreeFile.fromFolder(folder, file: ...)` | `OdbTreeFile.fromFolder(folder: folder, file: ...)` |

## 2.1.0

* Takes `fiber_opaldb_dart` 2.1.0, at `^2.1.0`: a tree can declare a folder per key by a getter, `FoldersOdb<Member> get members`, as well as by a method, `Member member(String key)`. Both keep the folders at `members/<key>/`, with the same files and layout, and read what the other wrote, so a tree moves from one form to the other with no migration.
* The guide shows both forms of a folder per key.

## 2.0.0

* Takes `fiber_opaldb_dart` 2.0.0, at `^2.0.0`, which renames the members named after a watch or a close: the teardown of a tree is `dispose`, and a disposed tree cannot be initialized again. The code the builder writes changes with it: a tree keeps its live value in `_live`, and its extension gives `dispose()` and `isDisposed`.
* The generated library starts with the license of `build.yaml`, `// GENERATED CODE - DO NOT MODIFY BY HAND` and `// ignore_for_file: type=lint`, and holds no other `ignore`; a test checks the example against the naming rules and that header.
* The guide calls the section on the end of a tree "Disposing of a tree".

| Removed | Replacement |
| --- | --- |
| `<Tree>.close()`, `<Tree>.isClosed` (generated) | `<Tree>.dispose()`, `<Tree>.isDisposed` |
| `OdbClosedError` | `OdbDisposedError` |
| `FileWatch` | `LiveFiles` |
| `OdbTreeRoot.watchOf`, `close`, `isClosed`, `onClose`, `requireOpen` | `OdbTreeRoot.liveOf`, `dispose`, `isDisposed`, `onDispose`, `requireNotDisposed` |
| `OdbTreeSlot.close`, `OdbTreeSlot.isClosed` | `OdbTreeSlot.dispose`, `OdbTreeSlot.isDisposed` |
| `OdbFlag.close`, `OdbExists.close`, `OdbAutosave.close` | `OdbFlag.dispose`, `OdbExists.dispose`, `OdbAutosave.dispose` |

## 1.0.5

* Takes `fiber_opaldb_dart` 1.1.2, at `^1.1.2`, whose builder writes closures without a type on their parameters (`holderOf: (model) => model.title`): the generated code analyzes without a warning under `avoid_types_on_closure_parameters`, which this package now reports as a warning.

## 1.0.4

* A source build of the engine without `core_path` reads the engine repository from `../core`, the folder the team now clones it in, and still from `../engine` when there is no `../core`. `tool/prebuilt_check.dart` compares the libraries with the same clone.
* `tool/dev_setup.sh` clones the three repositories into `native`, `dart` and `core`, and points this package at `../dart`.

## 1.0.3

* Takes `fiber_opaldb_dart` 1.1.1, at `^1.1.1`, which accepts `xml` from 7.0.1: an app that also depends on `flutter_svg` resolves again.

## 1.0.2

* Takes `fiber_opaldb_dart` 1.1.0, at `^1.1.0`, and the latest version of each other dependency; requires Dart 3.14, which `fiber_opaldb_dart` 1.1.0 asks for.
* The libraries in `native/prebuilt/` are built from the engine repository at `b1bf8a3`, with its crates at their latest versions; the format of the data stays the same.

## 1.0.1

* Takes `fiber_opaldb_dart` 1.0.0 from pub.dev, at `^1.0.0`, in place of its git repository; the API and the code asset `package:fiber_opaldb/native` stay the same.

## 1.0.0

* The package of opaldb for the projects of the Fiber team: `package:fiber_opaldb/fiber_opaldb.dart` exports the API of `fiber_opaldb_dart` whole, so a project depends on `fiber_opaldb` alone, in Dart or in Flutter.
* Provides the native engine as the code asset `package:fiber_opaldb/native`, which the bindings of `fiber_opaldb_dart` name: the library of the engine repository, committed in `native/prebuilt/<target>/` for macOS, Linux and Windows on arm64 and x64, iOS and its simulators, and Android (arm64-v8a, armeabi-v7a, x86_64), handed over by the build hook once its bytes match the SHA-256 of its manifest. The hook never compiles, except with `hooks.user_defines.fiber_opaldb.source_build`, which builds the engine from the clone of the engine repository at `core_path`, for the developers of the engine.
* Declares the builder `fiber_opaldb:opaldb`, the builder of `fiber_opaldb_dart` whose generated code imports `package:fiber_opaldb/fiber_opaldb.dart`, and the commands `dart run fiber_opaldb:repair` and `dart run fiber_opaldb:sweep`.
* Adds `tool/prebuilt_check.dart`, which checks the libraries against their manifests, their systems and the sources of the engine repository, `tool/sdk_suite.dart`, which runs every test of `fiber_opaldb_dart` on the native engine, and `tool/dev_setup.sh`, which clones the three repositories side by side.
* Adds the guide in `doc/guide.md` and the examples: a library of books with a sealed value, and a design file changed by two designers at once.
