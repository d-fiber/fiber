<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_app_chrono</h1>

<p align="center">
  <strong>The app side of the automatic timing of a Flutter app: measures written by fiber_app, which can neither read nor delete them.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_app_chrono"><img src="https://img.shields.io/pub/v/fiber_app_chrono.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_app_chrono/score"><img src="https://img.shields.io/pub/points/fiber_app_chrono" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/services/chrono">Documentation</a> ·
  <a href="https://pub.dev/documentation/fiber_app_chrono/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/app/example/lib/main.dart">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/app/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/packages/shared/chrono">All the fiber_chrono packages</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

`fiber_app` uses it to time its own work. It only writes: the reads and the deletes belong to [fiber_services_chrono](https://pub.dev/packages/fiber_services_chrono). A measure taken while the timings are stopped runs untimed.

> `fiber_app_chrono` is part of [Fiber](https://github.com/d-fiber/fiber). It is the app side of [fiber_chrono](https://github.com/d-fiber/fiber/tree/main/packages/shared/chrono), for `fiber_app`.

## Installation

```sh
flutter pub add fiber_app_chrono
```

## Quick start

```dart
ChronoWriter.instance.measure(name: 'build_routes', run: buildRoutes);
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/app/example/lib/main.dart) for a small screen built on it.

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/services/chrono) in the Fiber documentation.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/LICENSE).
