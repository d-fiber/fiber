# Fiber

A Flutter framework in two dependencies: `fiber_app` for the screens and `fiber_services` for the data, built on shared core packages, an encrypted database, lint plugins and the `fiber` command.

Fiber is not on pub.dev. A project gets `fiber_app` and `fiber_services` from this repository as git dependencies, both at the same release tag, and never declares the inner packages they are made of. The encrypted database needs a `hooks` block in each pubspec, without which the app cannot open it. On the web, the database and the preferences are kept unencrypted.

|             | Android | iOS   | Linux | macOS  | Web | Windows |
|-------------|---------|-------|-------|--------|-----|---------|
| **Support** | SDK 24+ | 13.0+ | Any   | 10.15+ | Any | Any     |

## Documentation

The documentation is at [docs.page/d-fiber/fiber_flutter](https://docs.page/d-fiber/fiber_flutter): start with [Getting started](https://docs.page/d-fiber/fiber_flutter/getting-started), and read [Architecture](https://docs.page/d-fiber/fiber_flutter/architecture) for the rules every package follows.

## The packages

| Package | Folder | What it is |
| --- | --- | --- |
| [fiber_app](https://docs.page/d-fiber/fiber_flutter/app) | [fiber/app](fiber/app) | The app side: provider, navigator, assets, strings, format with money and measure, the test kit and `runApp` |
| [fiber_app_lints](https://docs.page/d-fiber/fiber_flutter/tooling/app-lints) | [fiber/app/lints](fiber/app/lints) | The analyzer plugin of the app side, turned on by `package:fiber_app/lints.yaml` |
| [fiber_provider_devtools](https://docs.page/d-fiber/fiber_flutter/app/devtools) | [fiber/app/devtools](fiber/app/devtools) | The DevTools tab of provider, shipped inside `fiber_app` |
| [fiber_services](https://docs.page/d-fiber/fiber_flutter/services) | [fiber/services](fiber/services) | The services side: `@Service` classes, the device, the jobs, the preferences and the test bed |
| [fiber_services_lints](https://docs.page/d-fiber/fiber_flutter/tooling/services-lints) | [fiber/services/lints](fiber/services/lints) | The analyzer plugin of the services side, turned on by `package:fiber_services/lints.yaml` |
| [fiber_cli](https://docs.page/d-fiber/fiber_flutter/tooling/cli) | [fiber/cli](fiber/cli) | The `fiber` command: creates a project and runs its commands from any folder |
| [fiber_env](https://docs.page/d-fiber/fiber_flutter/data/env) | [packages/core/env](packages/core/env) | `@Env` classes whose fields are typed constants read from a `.env` file at build time |
| [fiber_json](https://docs.page/d-fiber/fiber_flutter/data/json) | [packages/core/json](packages/core/json) | `@Json` models with a generated `fromJson` and `toJson` |
| [fiber_log](https://docs.page/d-fiber/fiber_flutter/data/log) | [packages/core/log](packages/core/log) | Encrypted logs, one run per launch, exported as JSON |
| [fiber_observable](https://docs.page/d-fiber/fiber_flutter/data/observable) | [packages/core/observable](packages/core/observable) | Values you read now and follow after |
| [fiber_parity](https://docs.page/d-fiber/fiber_flutter/data/parity) | [packages/core/parity](packages/core/parity) | Value equality from a list of `props`, without code generation |
| [fiber_database](https://docs.page/d-fiber/fiber_flutter/data/database) | [packages/database](packages/database) | One encrypted SQLite database shared by the packages that store data |
| [fiber_database_devtools](https://docs.page/d-fiber/fiber_flutter/data/database-devtools) | [packages/database/devtools](packages/database/devtools) | The DevTools tab of the database, shipped inside `fiber_database` |
| [fiber_lint_foundation](https://docs.page/d-fiber/fiber_flutter/tooling/lint-foundation) | [packages/lint](packages/lint) | The lint rules both analyzer plugins check |
| [fiber_analytika_foundation](https://docs.page/d-fiber/fiber_flutter/shared/analytika/foundation) | [packages/shared/analytika/foundation](packages/shared/analytika/foundation) | The tables of the analytics, shared by both sides |
| [fiber_analytika_app](https://docs.page/d-fiber/fiber_flutter/shared/analytika/app) | [packages/shared/analytika/app](packages/shared/analytika/app) | `AnalytikaApp`, which records the taps, scrolls and screens, exported by `fiber_app` |
| [fiber_analytika_services](https://docs.page/d-fiber/fiber_flutter/shared/analytika/services) | [packages/shared/analytika/services](packages/shared/analytika/services) | `Analytika`, started by a service: sessions, custom events, reads and deletions, exported by `fiber_services` |
| [fiber_network_media_foundation](https://docs.page/d-fiber/fiber_flutter/shared/network-media/foundation) | [packages/shared/network_media/foundation](packages/shared/network_media/foundation) | The table and the files of the media fetched from the network |
| [fiber_network_media_app](https://docs.page/d-fiber/fiber_flutter/shared/network-media/app) | [packages/shared/network_media/app](packages/shared/network_media/app) | Images of URLs kept on the device, exported by `fiber_app` |
| [fiber_network_media_services](https://docs.page/d-fiber/fiber_flutter/shared/network-media/services) | [packages/shared/network_media/services](packages/shared/network_media/services) | `NetworkMediaStore`, which lists and deletes the stored media |

A project declares only `fiber_app` and `fiber_services`. They bring every other package at the version they were tested with, and export what each side may use. [example](example) is a complete project, a small task app for mobile, desktop and the web on one services package, with tests on both sides.

## Working on the repository

[CONTRIBUTING.md](CONTRIBUTING.md) describes how to fetch the dependencies, run the checks, write the generated files again, change the docs site, open a pull request and make a release.
