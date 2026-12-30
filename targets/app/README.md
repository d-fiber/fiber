<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_app</h1>

<p align="center">
  <strong>The widget side of a Fiber app in one dependency.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_app"><img src="https://img.shields.io/pub/v/fiber_app.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_app/score"><img src="https://img.shields.io/pub/points/fiber_app" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/targets/app/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/app">Documentation</a> ·
  <a href="https://pub.dev/documentation/fiber_app/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/targets/app/example">Examples</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/targets/app/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/services/app">fiber_app_services</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

Screens and their state, routes, texts, assets, dates and prices, the analytics of the screens, and the tools that generate, check and test them. Your app imports the library of its family of devices, `package:fiber_app/mobile.dart`, `package:fiber_app/desktop.dart` or `package:fiber_app/web.dart`, and nothing else, not even `package:flutter`.

> `fiber_app` is part of [Fiber](https://github.com/d-fiber/fiber). It is one of the two umbrellas of a Fiber app and always comes with its sibling, [fiber_app_services](https://pub.dev/packages/fiber_app_services), and `main` starts the services before the app.

|             | Android | iOS   | Linux | macOS  | Web | Windows |
|-------------|---------|-------|-------|--------|-----|---------|
| **Support** | SDK 24+ | 13.0+ | Any   | 10.15+ | Any | Any     |

## Features

- **The state of each screen.** `ProviderNotifier`, `Provider` and `ProviderBuilder` with `select`, and a debug mode that explains each rebuild.
- **Typed routes.** `@NavigatorView` screens with typed parameters and results, redirects, transitions and deep links, generated into one router.
- **Typed assets and texts.** `dart run fiber_app:assets` and `dart run fiber_app:strings` write a getter for each file and each text, a method for a text with typed variables (`{i_tasks} New task`), and the `*_unused` and `*_clean` commands find and remove what nothing reads.
- **Dates, money and measures.** `Format` in the language of the app, exact `Money` in minor units, and measures such as `Length` and `Temperature` with their units.
- **Rules while you type.** The lints of [fiber_app_lints](https://pub.dev/packages/fiber_app_lints) keep the imports, the theme and the providers in line, with quick fixes.

## Installation

```sh
flutter pub add fiber_app
```

The app depends on `fiber_app` and on its services package, which depends on `fiber_app_services`. The `analysis_options.yaml` of the app turns on its rules:

```yaml
include: package:fiber_app/lints.yaml
```

## Quick start

```dart
import 'package:fiber_app/mobile.dart';
import 'package:services/services.dart';

import 'gen/app/routes.g.dart';
import 'gen/app/strings.g.dart';

Future<void> main() async {
  await FiberServices.initialize();
  await runApp(App(router: router(), title: () => S.app.title, strings: S.delegate));
}
```

A computer app imports `package:fiber_app/desktop.dart` and starts a `Desktop`, a web app imports `package:fiber_app/web.dart` and starts a `Web`, with the same parameters; only `App` takes the `orientation` of a phone.

`fiber_app` never starts your services and draws nothing on its own: the root widget behaves like the system it runs on and leaves the look to your screens.

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/app), with a page for [provider](https://docs.page/d-fiber/fiber/app/provider), the [navigator](https://docs.page/d-fiber/fiber/app/navigator), the [strings](https://docs.page/d-fiber/fiber/app/strings), the [assets](https://docs.page/d-fiber/fiber/app/assets), the [theme](https://docs.page/d-fiber/fiber/app/theme) and the [widgets](https://docs.page/d-fiber/fiber/app/widgets).
- [API reference](https://pub.dev/documentation/fiber_app/latest/) for every class and command.
- [Examples](https://github.com/d-fiber/fiber/tree/main/targets/app/example) for the root widget, the navigator, the typed assets and the strings, each on a screen or two.
- [Changelog](https://github.com/d-fiber/fiber/blob/main/targets/app/CHANGELOG.md) for everything the package offers and the changes of each version.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/targets/app/LICENSE).
