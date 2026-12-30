<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_services_blackbox</h1>

<p align="center">
  <strong>Automatic capture of the crashes of a Flutter app, Dart and native, read and deleted by time, kind, type, service call and device context.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_services_blackbox"><img src="https://img.shields.io/pub/v/fiber_services_blackbox.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_services_blackbox/score"><img src="https://img.shields.io/pub/points/fiber_services_blackbox" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/services/blackbox">Documentation</a> ·
  <a href="https://pub.dev/documentation/fiber_services_blackbox/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/services/example/lib/main.dart">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/services/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/packages/shared/blackbox">All the fiber_blackbox packages</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

`fiber_app_services` starts the capture with the services: every error nothing caught, of Dart, of Flutter, of a background isolate, and the crashes the native side wrote as the app died, read at the next launch. This package gives the services `Blackbox`: the crashes between two dates, after or before a date, of a kind or a type, of a service call, the fatal ones, the offline ones, grouped by type, and their deletion. The crashes stay on the device, encrypted, 30 days at most.

> `fiber_services_blackbox` is part of [Fiber](https://github.com/d-fiber/fiber). A Fiber app gets it through `fiber_app_services` and does not declare it.

## Installation

```sh
flutter pub add fiber_services_blackbox
```

## Quick start

```dart
final last = Blackbox.latest(10).value;
Blackbox.fatal.count.stream.listen(showFatalCount);
Blackbox.before(DateTime.now().subtract(const Duration(days: 7))).delete();
Blackbox.record(error: error, stackTrace: stackTrace);
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/services/example/lib/main.dart) for a small screen built on it.

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/services/blackbox) in the Fiber documentation.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/LICENSE).
