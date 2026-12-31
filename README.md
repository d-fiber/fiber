<h1 align="center">Fiber</h1>

<p align="center">
  <strong>A Flutter framework in two dependencies: <code>fiber_app</code> for the screens and <code>fiber_app_services</code> for the data.</strong>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="docs/getting-started.mdx">Getting started</a> |
  <a href="docs/architecture.mdx">Architecture</a> |
  <a href="example">Example</a> |
  <a href="CONTRIBUTING.md">Contributing</a>
</p>

This repository holds the packages of Fiber, each one released on its own, and what spans all of them: the documentation, the example project, the checks between the packages, the install of the `fiber` command and the scripts that set up a machine to work on Fiber. The packages move in step by step: the analyzer plugins and the packages the umbrellas are made of are here, and the umbrellas still live in repositories of their own.

## What it gives you

- **One command to start.** `bash install` checks the machine and installs the compiled `fiber`, which creates a project and runs its commands.
- **The documentation.** Written for docs.page in `docs/`, from the first project to the rules every package follows.
- **A complete example.** A small task app for mobile, desktop and the web on one services package, with tests on both sides.
- **Checks across the packages.** `tool/ci` runs over every package of this repository.
- **A machine ready in one script.** `tool/dev/clone.sh` clones `fiber_app_spec` beside this repository and makes the packages use each other.

## Getting started

```sh
FIBER_RELEASES_REPOSITORY=<owner>/<name> bash install
fiber create my_app
```

`install` checks Flutter, Dart and the GitHub CLI, then installs the compiled `fiber` from the private repository of its releases, which `FIBER_RELEASES_REPOSITORY` names and `gh` reads with your account.

A project declares only `fiber_app` and `fiber_app_services`, from pub.dev, at the versions `fiber create` writes. They bring every other package at the version they were tested with. The encrypted database needs a `hooks` block in each pubspec, without which the app cannot open it. On the web, the database and the preferences are kept unencrypted.

|             | Android | iOS   | Linux | macOS  | Web | Windows |
|-------------|---------|-------|-------|--------|-----|---------|
| **Support** | SDK 24+ | 13.0+ | Any   | 10.15+ | Any | Any     |

## The packages

Each package keeps its own `pubspec.yaml`, version and `CHANGELOG.md`, and is published to pub.dev from the tag `<package>-v<version>`. fiber_backend_services is not on pub.dev: a project takes it by git from `services/backend`, at its tag.

| Package | Folder | What it is |
| --- | --- | --- |
| [![fiber_lint](https://img.shields.io/pub/v/fiber_lint.svg?label=fiber_lint)](https://pub.dev/packages/fiber_lint) | [lints/core](lints/core) | The default lint rules of Fiber projects, with their quick fixes |
| [![fiber_services_lints](https://img.shields.io/pub/v/fiber_services_lints.svg?label=fiber_services_lints)](https://pub.dev/packages/fiber_services_lints) | [lints/services](lints/services) | The analyzer plugin of the services side, turned on by `package:fiber_app_services/lints.yaml` |
| [![fiber_app_lints](https://img.shields.io/pub/v/fiber_app_lints.svg?label=fiber_app_lints)](https://pub.dev/packages/fiber_app_lints) | [lints/targets/app](lints/targets/app) | The analyzer plugin of the app side, turned on by `package:fiber_app/lints.yaml` |
| [![fiber_env](https://img.shields.io/pub/v/fiber_env.svg?label=fiber_env)](https://pub.dev/packages/fiber_env) | [packages/core/env](packages/core/env) | Typed constants read from a `.env` file at build time |
| [![fiber_json](https://img.shields.io/pub/v/fiber_json.svg?label=fiber_json)](https://pub.dev/packages/fiber_json) | [packages/core/json](packages/core/json) | Models that read and write themselves as JSON, with a builder |
| [![fiber_log](https://img.shields.io/pub/v/fiber_log.svg?label=fiber_log)](https://pub.dev/packages/fiber_log) | [packages/core/log](packages/core/log) | Logs in the encrypted database: one run per launch, exported as JSON |
| [![fiber_observable](https://img.shields.io/pub/v/fiber_observable.svg?label=fiber_observable)](https://pub.dev/packages/fiber_observable) | [packages/core/observable](packages/core/observable) | Values to read now and follow after, that notify only on a real change |
| [![fiber_opaldb](https://img.shields.io/pub/v/fiber_opaldb.svg?label=fiber_opaldb)](https://pub.dev/packages/fiber_opaldb) | [packages/core/opaldb](packages/core/opaldb) | A local-first database: plain classes in a tree of files that git merges, with its engine prebuilt for every target |
| [![fiber_parity](https://img.shields.io/pub/v/fiber_parity.svg?label=fiber_parity)](https://pub.dev/packages/fiber_parity) | [packages/core/parity](packages/core/parity) | Value equality for immutable classes without code generation |
| [![fiber_database](https://img.shields.io/pub/v/fiber_database.svg?label=fiber_database)](https://pub.dev/packages/fiber_database) | [packages/database](packages/database) | One encrypted SQLite database with typed tables and migrations, and its DevTools extension |
| [![fiber_analytika](https://img.shields.io/pub/v/fiber_analytika.svg?label=fiber_analytika)](https://pub.dev/packages/fiber_analytika) | [packages/shared/analytika/foundation](packages/shared/analytika/foundation) | The tables, DAOs and shared values of the local-first analytics |
| [![fiber_app_analytika](https://img.shields.io/pub/v/fiber_app_analytika.svg?label=fiber_app_analytika)](https://pub.dev/packages/fiber_app_analytika) | [packages/shared/analytika/app](packages/shared/analytika/app) | The app side of the analytics: screens, sections, taps, scrolls and forms |
| [![fiber_services_analytika](https://img.shields.io/pub/v/fiber_services_analytika.svg?label=fiber_services_analytika)](https://pub.dev/packages/fiber_services_analytika) | [packages/shared/analytika/services](packages/shared/analytika/services) | The services side of the analytics: sessions, runs, typed events and reports |
| [![fiber_blackbox](https://img.shields.io/pub/v/fiber_blackbox.svg?label=fiber_blackbox)](https://pub.dev/packages/fiber_blackbox) | [packages/shared/blackbox/foundation](packages/shared/blackbox/foundation) | The table, records and capture of the crashes, Dart and native |
| [![fiber_app_blackbox](https://img.shields.io/pub/v/fiber_app_blackbox.svg?label=fiber_app_blackbox)](https://pub.dev/packages/fiber_app_blackbox) | [packages/shared/blackbox/app](packages/shared/blackbox/app) | The app side of the blackbox: the errors `fiber_app` writes |
| [![fiber_services_blackbox](https://img.shields.io/pub/v/fiber_services_blackbox.svg?label=fiber_services_blackbox)](https://pub.dev/packages/fiber_services_blackbox) | [packages/shared/blackbox/services](packages/shared/blackbox/services) | The services side of the blackbox: reads and deletes of the crashes |
| [![fiber_chrono](https://img.shields.io/pub/v/fiber_chrono.svg?label=fiber_chrono)](https://pub.dev/packages/fiber_chrono) | [packages/shared/chrono/foundation](packages/shared/chrono/foundation) | The table, records and device context of the timings of the service calls |
| [![fiber_app_chrono](https://img.shields.io/pub/v/fiber_app_chrono.svg?label=fiber_app_chrono)](https://pub.dev/packages/fiber_app_chrono) | [packages/shared/chrono/app](packages/shared/chrono/app) | The app side of the timings: the measures `fiber_app` writes |
| [![fiber_services_chrono](https://img.shields.io/pub/v/fiber_services_chrono.svg?label=fiber_services_chrono)](https://pub.dev/packages/fiber_services_chrono) | [packages/shared/chrono/services](packages/shared/chrono/services) | The services side of the timings: reads and deletes of the measures |
| [![fiber_network_media](https://img.shields.io/pub/v/fiber_network_media.svg?label=fiber_network_media)](https://pub.dev/packages/fiber_network_media) | [packages/shared/network_media/foundation](packages/shared/network_media/foundation) | The storage of the media fetched from the network, under a budget |
| [![fiber_app_network_media](https://img.shields.io/pub/v/fiber_app_network_media.svg?label=fiber_app_network_media)](https://pub.dev/packages/fiber_app_network_media) | [packages/shared/network_media/app](packages/shared/network_media/app) | Images of URLs, kept on the device and drawn with their blurhash |
| [![fiber_services_network_media](https://img.shields.io/pub/v/fiber_services_network_media.svg?label=fiber_services_network_media)](https://pub.dev/packages/fiber_services_network_media) | [packages/shared/network_media/services](packages/shared/network_media/services) | Lists, counts and deletes the media kept from the network |
| [![fiber_app_services](https://img.shields.io/pub/v/fiber_app_services.svg?label=fiber_app_services)](https://pub.dev/packages/fiber_app_services) | [services/app](services/app) | The services side: `@Service` classes, the device, the jobs, the preferences and the test bed |
| [![fiber_core_services](https://img.shields.io/pub/v/fiber_core_services.svg?label=fiber_core_services)](https://pub.dev/packages/fiber_core_services) | [services/core](services/core) | The service annotation and base class, and the scope that creates and disposes of the services in order |
| fiber_backend_services, by git at a tag `fiber_backend_services-v<version>` | [services/backend](services/backend) | The services of a scribe project and the capabilities they read, on the compiled engine it carries |
| [![fiber_app](https://img.shields.io/pub/v/fiber_app.svg?label=fiber_app)](https://pub.dev/packages/fiber_app) | [targets/app](targets/app) | The app side: provider, navigator, assets, strings, format with money and measure, the theme, the widgets, the test kit and `runApp`, with the DevTools tab of provider |
| fiber_backend, by git at a tag `fiber_backend-v<version>` | [targets/backend](targets/backend) | The routes, endpoints and middlewares of a backend, and the HTTP and WebSocket server, on fiber_backend_services |

## In this repository

| Folder | What it holds |
| --- | --- |
| [lints](lints) | The analyzer plugins: `core` is fiber_lint, `services` is fiber_services_lints, `targets/app` is fiber_app_lints. |
| [packages](packages) | The packages the umbrellas are made of: `core` for env, json, log, observable and parity, `database`, and `shared` for the features of three packages each, one pub workspace per feature. |
| [services](services) | The services packages: `app` is fiber_app_services, `core` is fiber_core_services, `backend` is fiber_backend_services. |
| [targets](targets) | The umbrellas of a target: `app` is fiber_app, with its examples and its DevTools tab, `backend` is fiber_backend. |
| [docs](docs) and `docs.json` | The documentation, written for docs.page. Start with `docs/getting-started.mdx`, and read `docs/architecture.mdx` for the rules every package follows. |
| [example](example) | A complete project, a small task app for mobile, desktop and the web on one services package, with tests on both sides. |
| [tool/ci](tool/ci) | The checks between the packages, run over this repository. |
| [.github](.github) | One CI for every package, which checks the packages a change touches and those that depend on them, and the workflow that publishes a package from its tag. |
| [tool/dev/clone.sh](tool/dev/clone.sh) | Clones `fiber_app_spec` beside this repository and writes the `pubspec_overrides.yaml` that make the packages use each other. |

## Contributing

[CONTRIBUTING.md](CONTRIBUTING.md) describes how to work on the repositories, run the checks, write the generated files again, change the docs and open a pull request. [SECURITY.md](SECURITY.md) says how to report a vulnerability.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](LICENSE).
