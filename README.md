# Fiber

A Flutter framework in two dependencies: `fiber_app` for the screens and `fiber_services` for the data, built on shared core packages, an encrypted database, lint plugins and the `fiber` command.

This private repository gathers what spans every package of Fiber: the documentation, the example project, the checks between the packages, the install of `fiber` and the scripts that set up a machine to work on Fiber. Each package lives in a repository of its own:

| Repository | Package | What it is |
| --- | --- | --- |
| [d-fiber/fiber_app](https://github.com/d-fiber/fiber_app) | `fiber_app` | The app side: provider, navigator, assets, strings, format with money and measure, the theme, the widgets, the test kit and `runApp`, with the DevTools tab of provider |
| [d-fiber/fiber_app_lints](https://github.com/d-fiber/fiber_app_lints) | `fiber_app_lints` | The analyzer plugin of the app side, on pub.dev, turned on by `package:fiber_app/lints.yaml` |
| [d-fiber/fiber_services](https://github.com/d-fiber/fiber_services) | `fiber_services` | The services side: `@Service` classes, the device, the jobs, the preferences and the test bed |
| [d-fiber/fiber_services_lints](https://github.com/d-fiber/fiber_services_lints) | `fiber_services_lints` | The analyzer plugin of the services side, on pub.dev, turned on by `package:fiber_services/lints.yaml` |
| [d-fiber/fiber_cli](https://github.com/d-fiber/fiber_cli) | `fiber_cli` | The `fiber` command: creates a project and runs its commands from any folder (private) |
| [d-fiber/fiber_forge](https://github.com/d-fiber/fiber_forge) | `fiber_forge` | fiber forge, the design of the apps in the browser, which `fiber forge` serves (private) |

A project declares only `fiber_app` and `fiber_services`, from their repositories by git, each at the commit `fiber create` writes, until they are on pub.dev. They bring every other package at the version they were tested with. The encrypted database needs a `hooks` block in each pubspec, without which the app cannot open it. On the web, the database and the preferences are kept unencrypted.

|             | Android | iOS   | Linux | macOS  | Web | Windows |
|-------------|---------|-------|-------|--------|-----|---------|
| **Support** | SDK 24+ | 13.0+ | Any   | 10.15+ | Any | Any     |

## Install

```sh
bash install
```

`install` checks Flutter, Dart and the GitHub CLI, then installs the compiled `fiber` from the releases of `d-fiber/fiber_cli`, which `gh` reads with your account.

## In this repository

- `docs/` and `docs.json`: the documentation, written for docs.page. Start with `docs/getting-started.mdx`, and read `docs/architecture.mdx` for the rules every package follows. docs.page only serves public repositories, so the site is not online while this repository is private.
- `example/`: a complete project, a small task app for mobile, desktop and the web on one services package, with tests on both sides.
- `tool/ci`: the checks between the packages, run over this repository and the clones beside it.
- `tool/dev/clone.sh`: clones every repository of Fiber beside this one and writes the `pubspec_overrides.yaml` that make them use each other.

[CONTRIBUTING.md](CONTRIBUTING.md) describes how to work on the repositories, run the checks, write the generated files again, change the docs and open a pull request.
