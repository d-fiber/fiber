<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_lint</h1>

<p align="center">
  <strong>The default lint rules of Fiber projects, with their quick fixes, a command that applies them and a command that checks them.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_lint"><img src="https://img.shields.io/pub/v/fiber_lint.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_lint/score"><img src="https://img.shields.io/pub/points/fiber_lint" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/lints/core/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_lint/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/lints/core/example/bin/main.dart">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/lints/core/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

A package turns the analyzer plugin on to get the rules, or a plugin of its own registers them next to its own rules. The package is pure Dart, as the analysis server needs to compile a plugin.

> `fiber_lint` is part of [Fiber](https://github.com/d-fiber/fiber). A Fiber app gets it through `fiber_app` and `fiber_app_services` and does not declare it.

## Features

- **One line to turn on.** The plugin runs in `dart analyze` and in the editor, with no plugin of your own to write.
- **Quick fixes.** Many rules come with a fix your editor applies, such as renaming a boolean with `is` or writing a body with `=>`.
- **A fix command.** `dart run fiber_lint:fix` applies the quick fixes to a whole package, or to some of its files, then formats what it changed and prints what is left to fix by hand.
- **A check command.** `dart run fiber_lint:check` reports every finding of a package without changing anything, the same on every run: a gate for the CI.
- **Reusable.** `commonLints` registers the same rules in a plugin of your own, and `runFixCommand` and `runCheckCommand` give that plugin its commands.

## Installation

```sh
dart pub add dev:fiber_lint
```

The fix and check commands need the package in `dev_dependencies`. A plugin of your own takes it in `dependencies` instead, with `dart pub add fiber_lint`.

## Quick start

Turn the plugin on in the `analysis_options.yaml` of the package:

```yaml
plugins:
  fiber_lint: ^2.0.0
```

After the first `pub get`, restart the analysis server once so it loads the plugin. Then `dart analyze` and the editor report the rules:

```dart
final class Settings {
  Settings();

  final bool enabled = true;
}
```

```text
warning - lib/settings.dart:4:14 - 'enabled' is a field, so it comes before the constructors and the methods. Move it to the top of the class. - fields_first
warning - lib/settings.dart:4:14 - The boolean 'enabled' is not named with 'is' in the affirmative. Name it with 'is' first, such as 'isEnabled', and rename its uses in other files with your editor. - boolean_name_is
```

`dart run fiber_lint:fix` then applies the quick fixes to the whole package, and `dart run fiber_lint:fix lib/settings.dart` to some of its files. It prints the findings no quick fix covers, and exits with 1 when some are left.

## Check command

`dart run fiber_lint:check` reports the findings of the whole package, and `dart run fiber_lint:check lib test` those of some of its files and folders. It changes nothing, so a CI runs it as its gate:

```yaml
- run: dart pub get
- run: dart run fiber_lint:check
```

```text
lib/vault.dart:12:10  warning  no_open_word  'open' is named with 'open', which does not say what it does. Name it after what it does: ...
1 finding in 1 file.
```

A finding is an error, a warning or a diagnostic of a rule of the plugin. The diagnostics come from `dart analyze`, run one context root at a time, each package the package holds, as its `example/`, from its own folder, and again until two runs in a row agree: the analysis server may drop the diagnostics of a plugin on a run, so a single `dart analyze` can miss some.

| Option | What it does |
| --- | --- |
| `--fatal-infos` | Reports the infos of the other rules too, as those of the linter. |
| `--format=json` | Prints the findings as one JSON object, `{"findings": [...]}`, each with its `path`, `line`, `column`, `severity`, `code` and `message`. |

| Exit code | Meaning |
| --- | --- |
| 0 | No finding. |
| 1 | Findings, printed. |
| 2 | The check could not run to the end: a target missing or out of the package, `dart analyze` failing, no two of its runs agreeing, or the analyzer plugins not starting. |

The fix command exits with the same codes.

## Rules of the naming guide

They are on as soon as the plugin is, as every other rule:

- `no_watch_word`: no declared name holds the word `watch`; a stream is named `stream`, a callback subscription `follow`. It reads the generated files too, so a generator that writes the word is seen.
- `no_scoped_verb`: a method is named after its operation, not its scope: `all.delete()` rather than `deleteAll()`, `key(id).get()` rather than `findById(id)`.
- `root_selectors`: a DAO, a store, a cache or a book reads and writes through a selector and an operation, and a class with `initialize` tears down with `dispose`, not `close`. `getOrSave` and the like are one operation.
- `initialized_flag`: a class with `initialize` exposes `Observable<bool> isInitialized`, and `initialize` returns nothing, unless it is the static factory that returns the ready instance, `static Future<Mailer> initialize(...)`, which has no `isInitialized`. It reads the packages that can give an `Observable`: fiber_observable, and those that depend on it or on an umbrella package that exports it.
- `no_open_word`: a function, a method or a named constructor says what it does, not `open`: `initialize` sets up, `connect` reaches a file or a socket, `start` begins a session, `unseal` decrypts. What the user sees opening keeps the word: the members of a widget, a `State`, a `Route` or a `NavigatorObserver`, of a type named after the navigation, as `RouteNavigation.open(location)`, and the names of what is shown, as `openSettings()` or `openInBrowser()`.

A package turns one off under the `diagnostics:` of the plugin:

```yaml
plugins:
  fiber_lint:
    version: ^2.0.0
    diagnostics:
      root_selectors: false
```

The API reference of each rule says what it reports and what it leaves alone. With a plugin that registers `commonLints`, as `fiber_app_lints`, a package turns them off under the `diagnostics:` of that plugin.

## In a plugin of your own

```dart
import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:fiber_lint/fiber_lint.dart';

final ExamplePlugin plugin = ExamplePlugin();

final class ExamplePlugin extends Plugin {
  @override
  String get name => 'example_lints';

  @override
  void register(PluginRegistry registry) => registry.registerLints(commonLints);
}
```

List one plugin only: this one, or a plugin that registers `commonLints`, as `fiber_app_lints`. The analyzer builds one package for all the plugins of a context root; when two plugins depend on versions of fiber_lint that do not agree, as `^2.0.0` and `^1.6.4`, that package does not resolve, no plugin runs at all, and `dart analyze` says nothing about it. `check` and `fix` catch it: they exit with 2 and say the plugins did not start. From Dart 3.15 the analyzer also skips the plugins you have not trusted; trust them once with `dart analyze --trust-plugins <package>`.

## Documentation

- [API reference](https://pub.dev/documentation/fiber_lint/latest/) for `Lint`, `commonLints` and `package:fiber_lint/fixer.dart`.
- [Example](https://github.com/d-fiber/fiber/blob/main/lints/core/example/bin/main.dart) for the list of the rules and the fix and check commands.
- [Changelog](https://github.com/d-fiber/fiber/blob/main/lints/core/CHANGELOG.md) for every rule and the changes of each version.

## Testing

`dart test` runs every test but the slow ones, tagged `slow`, which measure the time of the rules on huge libraries. Run them with:

```sh
dart test --run-skipped --tags slow
```

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/lints/core/LICENSE).
