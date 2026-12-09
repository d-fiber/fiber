# Fiber

A Flutter framework in two dependencies: `fiber_app` for the screens and `fiber_services` for the data, built on shared core packages, an encrypted database, lint plugins and the `fiber` command.

Fiber is not on pub.dev. A project gets `fiber_app` and `fiber_services` from this repository as git dependencies, both at the same release tag, and never declares the inner packages they are made of. The encrypted database needs a `hooks` block in each pubspec, without which the app cannot open it. The device is read by the native code of `fiber_services`, and by the browser on the web, where the database and the preferences are kept unencrypted:

|             | Android | iOS   | Linux | macOS  | Web | Windows |
|-------------|---------|-------|-------|--------|-----|---------|
| **Support** | SDK 24+ | 13.0+ | Any   | 10.15+ | Any | Any     |

## Getting started

A Fiber project is a small monorepo: `services/`, a package on `fiber_services` alone, and `app/`, the Flutter app on `fiber_app` and `../services`. The services never see a widget, and the app only sees the interfaces that `services` exports.

The `fiber` command writes that layout for you. Install it from this repository, where `<tag>` is a release tag such as `v1.0.0`:

```shell
dart pub global activate --source git https://github.com/d-fiber/fiber_flutter.git \
  --git-path fiber/cli --git-ref <tag>
fiber create my_app
cd my_app/app
flutter run
```

`fiber create` writes both pubspecs on the tag of the command, the lints, `main.dart`, one service, one screen and its tests, then runs `flutter create`, fetches the dependencies and runs the generators. See [fiber_cli](fiber/cli/README.md) for its options and for `fiber build`, `fiber test`, `fiber fix` and `fiber doctor`.

### Start the app

`main` is the same in every Fiber app. It awaits the services first, then runs the app side:

```dart
import 'package:fiber_app/fiber_app.dart';
import 'package:services/services.dart';

import 'gen/app_routes.g.dart';
import 'gen/strings.g.dart';

Future<void> main() async {
  await FiberServices.initialize();
  await runApp(FiberApp(router: router(), title: () => S.app.title));
}
```

`FiberServices.initialize()` opens the encrypted database, starts the logs, the preferences and the jobs, then creates your services in the order their constructors need; the one that calls `Analytika.initialize()` in its `init()` starts the analytics. `runApp` of `fiber_app` then starts `AnalytikaApp`, which records the screens, and shows the app. `router()` is generated from the screens marked `@NavigatorView`, and `S` from the texts of `app/lib/src/common/strings/strings.csv`.

### Write a service

A service is an interface the app reads, and a class marked `@Service()` that implements it in `services/lib/src/<group>/`:

```dart
import 'package:fiber_services/fiber_services.dart';

abstract interface class GreetingService {
  String greet(String name);
}

@Service()
final class GreetingServiceImpl extends ServiceImpl implements GreetingService {
  const GreetingServiceImpl();

  @override
  String greet(String name) {
    log.info(message: 'Greeted $name.');
    return 'Hello, $name';
  }
}
```

`fiber build` (or `dart run fiber_services:build` in `services/`) writes `FiberServices` and `Services` into `services/lib/gen/services.g.dart`. With the class in `lib/src/greeting/`, a provider of the app reads it as `Services.greeting.greeting`. `log`, `analytika` and `daemon` are getters of `ServiceImpl`, with nothing to inject.

The [example](example) is a complete project, a small task app with preferences, a typed table, a sync that waits for the network, and tests on both sides: start with [example/app/lib/main.dart](example/app/lib/main.dart) and [example/services/lib/src/tasks](example/services/lib/src/tasks). The example app has no platform folders: run `flutter create --empty .` in `example/app` before `flutter run`.

## The repository

| Package | Folder | What it is |
| --- | --- | --- |
| [fiber_app](fiber/app/README.md) | `fiber/app` | The app side: provider, navigator, assets, strings, format with money and measure, the test kit and `runApp` |
| [fiber_app_lints](fiber/app/lints/README.md) | `fiber/app/lints` | The analyzer plugin of the app side, turned on by `package:fiber_app/lints.yaml` |
| [fiber_provider_devtools](fiber/app/devtools/README.md) | `fiber/app/devtools` | The DevTools tab of provider, shipped inside `fiber_app` |
| [fiber_services](fiber/services/README.md) | `fiber/services` | The services side: `@Service` classes, the device, the jobs, the preferences and the test bed |
| [fiber_services_lints](fiber/services/lints/README.md) | `fiber/services/lints` | The analyzer plugin of the services side, turned on by `package:fiber_services/lints.yaml` |
| [fiber_cli](fiber/cli/README.md) | `fiber/cli` | The `fiber` command: creates a project and runs its commands from any folder |
| [fiber_env](packages/core/env/README.md) | `packages/core/env` | `@Env` classes whose fields are typed constants read from a `.env` file at build time |
| [fiber_json](packages/core/json/README.md) | `packages/core/json` | `@Json` models with a generated `fromJson` and `toJson` |
| [fiber_log](packages/core/log/README.md) | `packages/core/log` | Encrypted logs, one run per launch, exported as JSON |
| [fiber_observable](packages/core/observable/README.md) | `packages/core/observable` | Values you read now and follow after |
| [fiber_parity](packages/core/parity/README.md) | `packages/core/parity` | Value equality from a list of `props`, without code generation |
| [fiber_database](packages/database/README.md) | `packages/database` | One encrypted SQLite database shared by the packages that store data |
| [fiber_lint_foundation](packages/lint/README.md) | `packages/lint` | The lint rules both analyzer plugins check |
| [fiber_analytika_foundation](packages/shared/analytika/foundation/README.md) | `packages/shared/analytika/foundation` | The tables of the analytics, shared by both sides |
| [fiber_analytika_app](packages/shared/analytika/app/README.md) | `packages/shared/analytika/app` | `AnalytikaApp`, which records the taps, scrolls and screens, exported by `fiber_app` |
| [fiber_analytika_services](packages/shared/analytika/services/README.md) | `packages/shared/analytika/services` | `Analytika`, started by a service: sessions, custom events, reads and deletions, exported by `fiber_services` |
| [fiber_network_media_foundation](packages/shared/network_media/foundation/README.md) | `packages/shared/network_media/foundation` | The table and the files of the media fetched from the network |
| [fiber_network_media_app](packages/shared/network_media/app/README.md) | `packages/shared/network_media/app` | Images of URLs kept on the device, exported by `fiber_app` |
| [fiber_network_media_services](packages/shared/network_media/services/README.md) | `packages/shared/network_media/services` | `NetworkMediaStore`, which lists and deletes the stored media |
| [app](example/app/lib/main.dart) | `example/app` | The example app |
| [services](example/services/lib/services.dart) | `example/services` | The services of the example app |

A project declares only `fiber_app` and `fiber_services`. They bring every other package at the version they were tested with, and export what each side may use.

## The rules

A few rules shape every package, and the CI fails when one is broken:

- **The app side writes, the services side owns the data.** `fiber_app` holds the UI and the providers, and only writes logs and analytics. `fiber_services` reads, updates and deletes what is stored. The services side never depends on `fiber_app`.
- **No dependency cycles.** A package may depend on a package of another folder, as long as nothing loops back. The core packages and the database never depend on the services side.
- **A shared feature is three packages.** `packages/shared/<name>/` holds a `foundation` used by both sides, an `app` package for `fiber_app` and a `services` package for `fiber_services`. `app` and `services` never depend on each other.
- **Native code lives in `fiber_services` alone**, the one Flutter plugin of the repository.

[doc/architecture.md](doc/architecture.md) explains each rule and the check that enforces it.

## Working on the repository

The packages depend on each other through `path:`, and so does the example, so a change is seen everywhere at once. Fetch the dependencies in the package you work on, with `flutter pub get` or `dart pub get`, then run its checks:

```shell
dart run tool/ci/bin/check_all.dart
cd packages/core/parity && dart analyze --fatal-infos . && dart test
```

`check_all.dart` runs every `tool/ci/bin/check_*.dart` script: the license header, no comments in YAML, JSON and native files, no records, versions that match their CHANGELOG, and the rules above. Each script also runs alone from the root, such as `dart run tool/ci/bin/check_layers.dart`.

The generated files are committed, and the CI fails when one is out of date. After a change to a generator or to the example, write them again:

```shell
(cd example/services && dart run fiber_services:build)
(cd example/app && dart run fiber_app:strings lib/src/common/strings/strings.csv)
(cd example/app && dart run fiber_app:assets && dart run fiber_app:build)
```

The services go first, since the screens read `Services`.

[CONTRIBUTING.md](CONTRIBUTING.md) describes the pull request flow, the Flutter version the CI pins, and how a release is made.
