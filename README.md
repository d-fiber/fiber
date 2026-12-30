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

This repository holds the packages of Fiber, each one released on its own, and what spans all of them: the documentation, the example project, the checks between the packages, the install of the `fiber` command and the scripts that set up a machine to work on Fiber. The packages move in step by step: the analyzer plugins are here, and the other packages still live in repositories of their own.

## What it gives you

- **One command to start.** `bash install` checks the machine and installs the compiled `fiber`, which creates a project and runs its commands.
- **The documentation.** Written for docs.page in `docs/`, from the first project to the rules every package follows.
- **A complete example.** A small task app for mobile, desktop and the web on one services package, with tests on both sides.
- **Checks across the packages.** `tool/ci` runs over this repository and the clones beside it.
- **A machine ready in one script.** `tool/dev/clone.sh` clones every repository of Fiber beside this one and makes them use each other.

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

Each package keeps its own `pubspec.yaml`, version and `CHANGELOG.md`, and is published to pub.dev from the tag `<package>-v<version>`.

| Package | Folder | What it is |
| --- | --- | --- |
| [![fiber_lint](https://img.shields.io/pub/v/fiber_lint.svg?label=fiber_lint)](https://pub.dev/packages/fiber_lint) | [lints/core](lints/core) | The default lint rules of Fiber projects, with their quick fixes |
| [![fiber_services_lints](https://img.shields.io/pub/v/fiber_services_lints.svg?label=fiber_services_lints)](https://pub.dev/packages/fiber_services_lints) | [lints/services](lints/services) | The analyzer plugin of the services side, turned on by `package:fiber_app_services/lints.yaml` |
| [![fiber_app_lints](https://img.shields.io/pub/v/fiber_app_lints.svg?label=fiber_app_lints)](https://pub.dev/packages/fiber_app_lints) | [lints/targets/app](lints/targets/app) | The analyzer plugin of the app side, turned on by `package:fiber_app/lints.yaml` |

## The family

| Repository | Package | What it is |
| --- | --- | --- |
| [d-fiber/fiber_app](https://github.com/d-fiber/fiber_app) | `fiber_app` | The app side: provider, navigator, assets, strings, format with money and measure, the theme, the widgets, the test kit and `runApp`, with the DevTools tab of provider |
| [d-fiber/fiber_app_services](https://github.com/d-fiber/fiber_app_services) | `fiber_app_services` | The services side: `@Service` classes, the device, the jobs, the preferences and the test bed |

## In this repository

| Folder | What it holds |
| --- | --- |
| [lints](lints) | The analyzer plugins: `core` is fiber_lint, `services` is fiber_services_lints, `targets/app` is fiber_app_lints. |
| [docs](docs) and `docs.json` | The documentation, written for docs.page. Start with `docs/getting-started.mdx`, and read `docs/architecture.mdx` for the rules every package follows. |
| [example](example) | A complete project, a small task app for mobile, desktop and the web on one services package, with tests on both sides. |
| [tool/ci](tool/ci) | The checks between the packages, run over this repository and the clones beside it. |
| [.github](.github) | One CI for every package, which checks the packages a change touches and those that depend on them, and the workflow that publishes a package from its tag. |
| [tool/dev/clone.sh](tool/dev/clone.sh) | Clones every repository of Fiber beside this one and writes the `pubspec_overrides.yaml` that make them use each other. |

## Contributing

[CONTRIBUTING.md](CONTRIBUTING.md) describes how to work on the repositories, run the checks, write the generated files again, change the docs and open a pull request. [SECURITY.md](SECURITY.md) says how to report a vulnerability.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](LICENSE).
