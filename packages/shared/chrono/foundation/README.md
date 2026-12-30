<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_chrono</h1>

<p align="center">
  <strong>The table, the records, the device context and the hot path of the timings of the service calls of a Flutter app.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_chrono"><img src="https://img.shields.io/pub/v/fiber_chrono.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_chrono/score"><img src="https://img.shields.io/pub/points/fiber_chrono" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/services/chrono">Documentation</a> ·
  <a href="https://pub.dev/documentation/fiber_chrono/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/foundation/example/lib/main.dart">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/foundation/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/packages/shared/chrono">All the fiber_chrono packages</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

It is the part both sides of the timings build on: [fiber_services_chrono](https://pub.dev/packages/fiber_services_chrono) times every service call and reads and deletes the calls through it, and [fiber_app_chrono](https://pub.dev/packages/fiber_app_chrono) writes the measures of `fiber_app` through it. Each call is kept with the call it was made from and a `DeviceSnapshot` of the moment, in the encrypted table `chrono_calls`, 30 days at most. An app does not depend on it directly.

> `fiber_chrono` is part of [Fiber](https://github.com/d-fiber/fiber). A Fiber app gets it through `fiber_app_services` and does not declare it.

## Installation

```sh
flutter pub add fiber_chrono
```

## Quick start

```dart
import 'package:fiber_chrono/fiber_chrono.dart';

Future<void> main() async {
  await ChronoEngine.instance.start();
  const member = ChronoMember(service: 'CartService', method: 'load');
  ChronoRecorder.instance.sync(member: member, call: () => 42);
  ChronoEngine.instance.flush();
  print(CallSelection(const CallQuery()).count.value); // 1
  await ChronoEngine.instance.stop();
}
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/foundation/example/lib/main.dart) for a small screen built on it.

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/services/chrono) in the Fiber documentation.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/LICENSE).
