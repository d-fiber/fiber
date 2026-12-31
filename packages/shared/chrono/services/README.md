<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_services_chrono</h1>

<p align="center">
  <strong>Automatic timing of the service calls of a Flutter app, read and deleted by time, member, outcome and device context.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_services_chrono"><img src="https://img.shields.io/pub/v/fiber_services_chrono.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_services_chrono/score"><img src="https://img.shields.io/pub/points/fiber_services_chrono" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/services/chrono">Documentation</a> ·
  <a href="https://pub.dev/documentation/fiber_services_chrono/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/services/example/lib/main.dart">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/services/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/packages/shared/chrono">All the fiber_chrono packages</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

`fiber_app_services` times every call of a service on its own, with no code in the service, and starts the timings with the services. This package gives the services `Chrono`: the calls between two dates, after or before a date, of a service or a method, the slowest, the failed, the offline ones, the timings per method (p50, p95, p99), the tree of a call, and their deletion. The calls stay on the device, encrypted, 30 days at most.

> `fiber_services_chrono` is part of [Fiber](https://github.com/d-fiber/fiber). A Fiber app gets it through `fiber_app_services` and does not declare it.

## Installation

```sh
flutter pub add fiber_services_chrono
```

## Quick start

```dart
final slowest = Chrono.slowest(10).value;
Chrono.service('CartService').timings.stream.listen(showTimings);
Chrono.before(DateTime.now().subtract(const Duration(days: 7))).delete();
final image = Chrono.measure(name: 'resize_photo', run: () => resize(photo));
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/services/example/lib/main.dart) for a small screen built on it.

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/services/chrono) in the Fiber documentation.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/LICENSE).
