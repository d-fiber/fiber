<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_blackbox</h1>

<p align="center">
  <strong>The table, the records and the capture of the crashes of a Flutter app, Dart and native, with the service call and the device context of each.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_blackbox"><img src="https://img.shields.io/pub/v/fiber_blackbox.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_blackbox/score"><img src="https://img.shields.io/pub/points/fiber_blackbox" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/services/blackbox">Documentation</a> ·
  <a href="https://pub.dev/documentation/fiber_blackbox/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/foundation/example/lib/main.dart">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/foundation/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/packages/shared/blackbox">All the fiber_blackbox packages</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

It is the part both sides of the crashes build on: [fiber_services_blackbox](https://pub.dev/packages/fiber_services_blackbox) captures every crash and reads and deletes them through it, and [fiber_app_blackbox](https://pub.dev/packages/fiber_app_blackbox) writes the errors `fiber_app` catches through it. Each crash is kept with the timed call it went out of and the `DeviceSnapshot` of [fiber_chrono](https://pub.dev/packages/fiber_chrono), in the encrypted table `blackbox_crashes`, 30 days at most. An app does not depend on it directly.

> `fiber_blackbox` is part of [Fiber](https://github.com/d-fiber/fiber). A Fiber app gets it through `fiber_app_services` and does not declare it.

## Installation

```sh
flutter pub add fiber_blackbox
```

## Quick start

```dart
import 'package:fiber_blackbox/fiber_blackbox.dart';

Future<void> main() async {
  await BlackboxEngine.instance.start();
  BlackboxEngine.instance.record(error: StateError('empty'), stackTrace: StackTrace.current, kind: CrashKind.dart, isFatal: false);
  print(CrashSelection(const CrashQuery()).count.value); // 1
  await BlackboxEngine.instance.stop();
}
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/foundation/example/lib/main.dart) for a small screen built on it.

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/services/blackbox) in the Fiber documentation.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/LICENSE).
