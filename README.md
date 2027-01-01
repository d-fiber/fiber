<h1 align="center">
  <a href="https://fiber.tools/docs">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="240">
    </picture>
  </a>
</h1>

<p align="center">
  <strong>A Flutter framework in two dependencies: <code>fiber_app</code> for the screens and <code>fiber_app_services</code> for the data.</strong>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://pub.dev/packages/fiber_app"><img src="https://img.shields.io/pub/v/fiber_app.svg?label=fiber_app" alt="fiber_app on pub.dev"></a>
  <a href="https://pub.dev/packages/fiber_app_services"><img src="https://img.shields.io/pub/v/fiber_app_services.svg?label=fiber_app_services" alt="fiber_app_services on pub.dev"></a>
  <a href="https://fiber.tools/docs"><img src="https://img.shields.io/badge/docs-fiber.tools-blue.svg" alt="Documentation"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://fiber.tools/docs">Documentation</a> ·
  <a href="https://fiber.tools/docs/getting-started">Getting started</a> ·
  <a href="https://fiber.tools/docs/architecture">Architecture</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/example">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md">Contributing</a>
</p>

A Fiber project is a services package on `fiber_app_services` and one Flutter app per family of devices on `fiber_app`. The services own the data and never see a widget; the app draws the screens and reads the services through the interfaces they export. Everything else, the encrypted database, the logs, the analytics, the crash and timing records, the lints, comes with those two packages at the versions they were tested with.

```dart
// services/lib/src/greeting/greeting_service.dart
abstract interface class GreetingService {
  String greet(String name);
}

@Service()
final class GreetingServiceImpl extends ServiceImpl implements GreetingService {
  @override
  String greet(String name) => 'Hello, $name';
}
```

```dart
// app/lib/main.dart
Future<void> main() async {
  await FiberServices.initialize();
  await runApp(App(router: router(), title: () => S.common.name, theme: const Theme(), strings: S.delegate));
}
```

## Getting started

The `fiber` command creates a project and runs its commands. The script of [bin/fiber](bin/fiber) installs the compiled `fiber` of your system from the public releases of this repository and checks its SHA-256, without a GitHub account; [the page of the command](https://fiber.tools/docs/tooling/cli) gives the one for Windows and every option of the scripts:

```sh
curl -fsSL https://raw.githubusercontent.com/d-fiber/fiber/main/bin/fiber/install.sh | sh
fiber create my_app
cd my_app/app
flutter run
```

[Getting started](https://fiber.tools/docs/getting-started) walks through the project `fiber create` writes, a first screen and a first service.

|             | Android | iOS   | Linux | macOS  | Web | Windows |
|-------------|---------|-------|-------|--------|-----|---------|
| **Support** | SDK 24+ | 13.0+ | Any   | 10.15+ | Any | Any     |

The encrypted database needs a `hooks` block in each pubspec, without which the app cannot open it. On the web, the database and the preferences are kept unencrypted.

## Packages

A project declares only the two umbrellas, `fiber_app` and `fiber_app_services`; they bring every other package. Each package keeps its own version and `CHANGELOG.md`, and is published from the tag `<package>-v<version>`.

### Umbrellas

| Package | What it is |
| --- | --- |
| [![fiber_app](https://img.shields.io/pub/v/fiber_app.svg?label=fiber_app)](https://github.com/d-fiber/fiber/tree/main/targets/app) | The app side: provider, navigator, typed assets and strings, format with money and measure, the theme, the widgets, the test kit and `runApp` |
| [![fiber_app_services](https://img.shields.io/pub/v/fiber_app_services.svg?label=fiber_app_services)](https://github.com/d-fiber/fiber/tree/main/services/app) | The services side: `@Service` classes, the device, the jobs, the preferences and the test bed |
| [![fiber_backend](https://img.shields.io/pub/v/fiber_backend.svg?label=fiber_backend)](https://github.com/d-fiber/fiber/tree/main/targets/backend) | The routes of a backend and the server that serves them |
| [![fiber_backend_services](https://img.shields.io/pub/v/fiber_backend_services.svg?label=fiber_backend_services)](https://github.com/d-fiber/fiber/tree/main/services/backend) | The services of a backend and the capabilities they read |
| [![fiber_backend_engine](https://img.shields.io/pub/v/fiber_backend_engine.svg?label=fiber_backend_engine)](https://github.com/d-fiber/fiber/tree/main/packages/backend_engine) | The compiled engine both backend packages run on, prebuilt for every target |

### Shared features

Each feature is three packages: a foundation both sides build on, an `app` package for `fiber_app` and a `services` package for `fiber_app_services`.

| Feature | Foundation | App side | Services side |
| --- | --- | --- | --- |
| [Analytics](https://github.com/d-fiber/fiber/tree/main/packages/shared/analytika) | [![fiber_analytika](https://img.shields.io/pub/v/fiber_analytika.svg?label=fiber_analytika)](https://github.com/d-fiber/fiber/tree/main/packages/shared/analytika/foundation) | [![fiber_app_analytika](https://img.shields.io/pub/v/fiber_app_analytika.svg?label=fiber_app_analytika)](https://github.com/d-fiber/fiber/tree/main/packages/shared/analytika/app) | [![fiber_services_analytika](https://img.shields.io/pub/v/fiber_services_analytika.svg?label=fiber_services_analytika)](https://github.com/d-fiber/fiber/tree/main/packages/shared/analytika/services) |
| [Crashes](https://github.com/d-fiber/fiber/tree/main/packages/shared/blackbox) | [![fiber_blackbox](https://img.shields.io/pub/v/fiber_blackbox.svg?label=fiber_blackbox)](https://github.com/d-fiber/fiber/tree/main/packages/shared/blackbox/foundation) | [![fiber_app_blackbox](https://img.shields.io/pub/v/fiber_app_blackbox.svg?label=fiber_app_blackbox)](https://github.com/d-fiber/fiber/tree/main/packages/shared/blackbox/app) | [![fiber_services_blackbox](https://img.shields.io/pub/v/fiber_services_blackbox.svg?label=fiber_services_blackbox)](https://github.com/d-fiber/fiber/tree/main/packages/shared/blackbox/services) |
| [Timings](https://github.com/d-fiber/fiber/tree/main/packages/shared/chrono) | [![fiber_chrono](https://img.shields.io/pub/v/fiber_chrono.svg?label=fiber_chrono)](https://github.com/d-fiber/fiber/tree/main/packages/shared/chrono/foundation) | [![fiber_app_chrono](https://img.shields.io/pub/v/fiber_app_chrono.svg?label=fiber_app_chrono)](https://github.com/d-fiber/fiber/tree/main/packages/shared/chrono/app) | [![fiber_services_chrono](https://img.shields.io/pub/v/fiber_services_chrono.svg?label=fiber_services_chrono)](https://github.com/d-fiber/fiber/tree/main/packages/shared/chrono/services) |
| [Network media](https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media) | [![fiber_network_media](https://img.shields.io/pub/v/fiber_network_media.svg?label=fiber_network_media)](https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/foundation) | [![fiber_app_network_media](https://img.shields.io/pub/v/fiber_app_network_media.svg?label=fiber_app_network_media)](https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/app) | [![fiber_services_network_media](https://img.shields.io/pub/v/fiber_services_network_media.svg?label=fiber_services_network_media)](https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/services) |

### Core

| Package | What it is |
| --- | --- |
| [![fiber_core_services](https://img.shields.io/pub/v/fiber_core_services.svg?label=fiber_core_services)](https://github.com/d-fiber/fiber/tree/main/services/core) | The service annotation and base class, and the scope that creates and disposes of the services in order |
| [![fiber_database](https://img.shields.io/pub/v/fiber_database.svg?label=fiber_database)](https://github.com/d-fiber/fiber/tree/main/packages/database) | One encrypted SQLite database with typed tables and migrations, and its DevTools extension |
| [![fiber_log](https://img.shields.io/pub/v/fiber_log.svg?label=fiber_log)](https://github.com/d-fiber/fiber/tree/main/packages/core/log) | Logs in the encrypted database: one run per launch, exported as JSON |
| [![fiber_observable](https://img.shields.io/pub/v/fiber_observable.svg?label=fiber_observable)](https://github.com/d-fiber/fiber/tree/main/packages/core/observable) | Values to read now and follow after, that notify only on a real change |
| [![fiber_json](https://img.shields.io/pub/v/fiber_json.svg?label=fiber_json)](https://github.com/d-fiber/fiber/tree/main/packages/core/json) | Models that read and write themselves as JSON, with a builder |
| [![fiber_env](https://img.shields.io/pub/v/fiber_env.svg?label=fiber_env)](https://github.com/d-fiber/fiber/tree/main/packages/core/env) | Typed constants read from a `.env` file at build time |
| [![fiber_opaldb](https://img.shields.io/pub/v/fiber_opaldb.svg?label=fiber_opaldb)](https://github.com/d-fiber/fiber/tree/main/packages/core/opaldb) | A local-first database: plain classes in a tree of files that git merges, with its engine prebuilt for every target |
| [![fiber_parity](https://img.shields.io/pub/v/fiber_parity.svg?label=fiber_parity)](https://github.com/d-fiber/fiber/tree/main/packages/core/parity) | Value equality for immutable classes without code generation |

### Lints

| Package | What it is |
| --- | --- |
| [![fiber_lint](https://img.shields.io/pub/v/fiber_lint.svg?label=fiber_lint)](https://github.com/d-fiber/fiber/tree/main/lints/core) | The default lint rules of Fiber projects, with their quick fixes |
| [![fiber_app_lints](https://img.shields.io/pub/v/fiber_app_lints.svg?label=fiber_app_lints)](https://github.com/d-fiber/fiber/tree/main/lints/targets/app) | The analyzer plugin of the app side, turned on by `package:fiber_app/lints.yaml` |
| [![fiber_services_lints](https://img.shields.io/pub/v/fiber_services_lints.svg?label=fiber_services_lints)](https://github.com/d-fiber/fiber/tree/main/lints/services) | The analyzer plugin of the services side, turned on by `package:fiber_app_services/lints.yaml` |

## Documentation

- [fiber.tools/docs](https://fiber.tools/docs): the guides of [fiber_app](https://fiber.tools/docs/app), of [fiber_app_services](https://fiber.tools/docs/services) and of the [tooling](https://fiber.tools/docs/tooling/cli).
- [Architecture](https://fiber.tools/docs/architecture): the rules every package follows and the check that enforces each one.
- [example](https://github.com/d-fiber/fiber/tree/main/example): a small task app for mobile, desktop and the web on one services package, with tests on both sides.
- The API reference of each package on pub.dev, linked from its README.

## Repository

| Folder | What it holds |
| --- | --- |
| [targets](https://github.com/d-fiber/fiber/tree/main/targets) | The umbrellas of the app and of the backend, `fiber_app` and `fiber_backend` |
| [services](https://github.com/d-fiber/fiber/tree/main/services) | The services packages: `app`, `core` and `backend` |
| [packages](https://github.com/d-fiber/fiber/tree/main/packages) | The packages the umbrellas are made of: `core`, `database`, and `shared` with one pub workspace per feature |
| [lints](https://github.com/d-fiber/fiber/tree/main/lints) | The lint rules and the analyzer plugins |
| [docs](https://github.com/d-fiber/fiber/tree/main/docs) | The documentation site, published at [fiber.tools/docs](https://fiber.tools/docs) |
| [example](https://github.com/d-fiber/fiber/tree/main/example) | The example project |
| [tool](https://github.com/d-fiber/fiber/tree/main/tool) | The checks between the packages, in `tool/ci`, and the setup of a machine, in `tool/dev` |

One CI checks the packages a change touches and those that depend on them.

## Contributing

Read [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) to set up the repository, run the checks and open a pull request. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains, never in an issue.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/LICENSE).
