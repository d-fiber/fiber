<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_app_analytika</h1>

<p align="center">
  <strong>The analytics of the app side: the screens, taps, scrolls, text fields and sections a user goes through, written as visits into the sessions of the services.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_app_analytika"><img src="https://img.shields.io/pub/v/fiber_app_analytika.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_app_analytika/score"><img src="https://img.shields.io/pub/points/fiber_app_analytika" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/analytika/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/app#recording-the-analytics">Documentation</a> ·
  <a href="https://pub.dev/documentation/fiber_app_analytika/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/analytika/app/example/lib/main.dart">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/analytika/app/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/packages/shared/analytika">All the fiber_analytika packages</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

It only writes: reading, sending and deleting what was recorded is the job of [fiber_services_analytika](https://pub.dev/packages/fiber_services_analytika). Nothing is written until `Analytika.initialize()` runs, what is typed in a text field is never read, and a tap is kept as a position from 0 to 1 on each axis, never in pixels.

> `fiber_app_analytika` is part of [Fiber](https://github.com/d-fiber/fiber). A Fiber app gets it through `fiber_app` and does not declare it.

## Installation

```sh
flutter pub add fiber_app_analytika
```

## Quick start

Wrap the app in an `AnalytikaRoot` and give its navigator an `AnalytikaNavigatorObserver`: everything else is recorded with no code.

```dart
runApp(
  AnalytikaRoot(
    child: MaterialApp(navigatorObservers: [AnalytikaNavigatorObserver()], home: const ShopScreen()),
  ),
);
```

What you add is a stable name on the widgets your funnels and indicators count:

```dart
Tracked(
  id: const AnalytikaId('pay'),
  child: FilledButton(onPressed: onPay, child: const Text('Pay')),
)
```

The names of the screens, the labels of the taps and the names of the sections are read after decoding their percent encodings, and an email address, a phone number or a long token in them is recorded as `<redacted>`: a route named `/users/jane@example.com?tab=orders` is the screen `/users/<redacted>`, and a parameter of a screen that holds one is left out. An app whose names hold no personal data turns it off in `main`:

```dart
AnalytikaApp.isRedactingPersonalData = false;
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber/blob/main/packages/shared/analytika/app/example/lib/main.dart) for a small shop whose screens, taps, sections and checkout form are recorded.

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/app#recording-the-analytics) in the Fiber documentation.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/shared/analytika/LICENSE).
