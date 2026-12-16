<h1 align="center">Fiber</h1>

<p align="center">
  <strong>A Flutter framework in two dependencies: <code>fiber_app</code> for the screens and <code>fiber_services</code> for the data.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/access-Fiber%20team-informational.svg" alt="Private to the Fiber team">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="docs/getting-started.mdx">Getting started</a> |
  <a href="docs/architecture.mdx">Architecture</a> |
  <a href="example">Example</a> |
  <a href="CONTRIBUTING.md">Contributing</a>
</p>

This private repository gathers what spans every package of Fiber: the documentation, the example project, the checks between the packages, the install of the `fiber` command and the scripts that set up a machine to work on Fiber. Each package lives in a repository of its own.

## What it gives you

- **One command to start.** `bash install` checks the machine and installs the compiled `fiber`, which creates a project and runs its commands.
- **The documentation.** Written for docs.page in `docs/`, from the first project to the rules every package follows.
- **A complete example.** A small task app for mobile, desktop and the web on one services package, with tests on both sides.
- **Checks across the packages.** `tool/ci` runs over this repository and the clones beside it.
- **A machine ready in one script.** `tool/dev/clone.sh` clones every repository of Fiber beside this one and makes them use each other.

## Getting started

```sh
bash install
fiber create my_app
```

`install` checks Flutter, Dart and the GitHub CLI, then installs the compiled `fiber` from the releases of `d-fiber/fiber_cli`, which `gh` reads with your account.

A project declares only `fiber_app` and `fiber_services`, from their repositories by git, each at the commit `fiber create` writes, until they are on pub.dev. They bring every other package at the version they were tested with. The encrypted database needs a `hooks` block in each pubspec, without which the app cannot open it. On the web, the database and the preferences are kept unencrypted.

|             | Android | iOS   | Linux | macOS  | Web | Windows |
|-------------|---------|-------|-------|--------|-----|---------|
| **Support** | SDK 24+ | 13.0+ | Any   | 10.15+ | Any | Any     |

## The family

| Repository | Package | What it is |
| --- | --- | --- |
| [d-fiber/fiber_app](https://github.com/d-fiber/fiber_app) | `fiber_app` | The app side: provider, navigator, assets, strings, format with money and measure, the theme, the widgets, the test kit and `runApp`, with the DevTools tab of provider |
| [d-fiber/fiber_app_lints](https://github.com/d-fiber/fiber_app_lints) | `fiber_app_lints` | The analyzer plugin of the app side, on pub.dev, turned on by `package:fiber_app/lints.yaml` |
| [d-fiber/fiber_services](https://github.com/d-fiber/fiber_services) | `fiber_services` | The services side: `@Service` classes, the device, the jobs, the preferences and the test bed |
| [d-fiber/fiber_services_lints](https://github.com/d-fiber/fiber_services_lints) | `fiber_services_lints` | The analyzer plugin of the services side, on pub.dev, turned on by `package:fiber_services/lints.yaml` |
| [d-fiber/fiber_cli](https://github.com/d-fiber/fiber_cli) | `fiber_cli` | The `fiber` command: creates a project and runs its commands from any folder (private) |
| [d-fiber/fiber_forge](https://github.com/d-fiber/fiber_forge) | `fiber_forge` | fiber forge, the design of the apps in the browser, which `fiber forge` serves (private) |

## In this repository

| Folder | What it holds |
| --- | --- |
| [docs](docs) and `docs.json` | The documentation, written for docs.page. Start with `docs/getting-started.mdx`, and read `docs/architecture.mdx` for the rules every package follows. docs.page only serves public repositories, so the site is not online while this repository is private. |
| [example](example) | A complete project, a small task app for mobile, desktop and the web on one services package, with tests on both sides. |
| [tool/ci](tool/ci) | The checks between the packages, run over this repository and the clones beside it. |
| [tool/dev/clone.sh](tool/dev/clone.sh) | Clones every repository of Fiber beside this one and writes the `pubspec_overrides.yaml` that make them use each other. |

## Contributing

[CONTRIBUTING.md](CONTRIBUTING.md) describes how to work on the repositories, run the checks, write the generated files again, change the docs and open a pull request. [SECURITY.md](SECURITY.md) says how to report a vulnerability.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](LICENSE).
