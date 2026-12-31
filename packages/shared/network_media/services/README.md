<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_services_network_media</h1>

<p align="center">
  <strong>A store that lists, counts and deletes the media the app keeps from the network, kind by kind, for a storage screen or a cleanup job of the services.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_services_network_media"><img src="https://img.shields.io/pub/v/fiber_services_network_media.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_services_network_media/score"><img src="https://img.shields.io/pub/points/fiber_services_network_media" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/network_media/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_services_network_media/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/network_media/services/example/lib/main.dart">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/network_media/services/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media">All the fiber_network_media packages</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

It reads the same table and the same folders as the app, so what it deletes is gone for the app too, and it draws nothing.

> `fiber_services_network_media` is part of [Fiber](https://github.com/d-fiber/fiber). A Fiber app gets it through `fiber_app_services` and does not declare it.

## Installation

```sh
flutter pub add fiber_services_network_media
```

## Quick start

```dart
import 'package:fiber_services_network_media/fiber_services_network_media.dart';

Future<void> main() async {
  await NetworkMediaStore.initialize();
  try {
    for (final usage in NetworkMediaStore.usage()) {
      print('${usage.kind.name}: ${usage.count} files, ${usage.bytes} bytes');
    }
    await NetworkMediaStore.kind(MediaKind.image).delete();
    await NetworkMediaStore.olderThan(age: const Duration(days: 30)).delete();
  } finally {
    await NetworkMediaStore.dispose();
  }
}
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber/blob/main/packages/shared/network_media/services/example/lib/main.dart) for a storage screen that counts and clears the media of each kind.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/shared/network_media/LICENSE).
