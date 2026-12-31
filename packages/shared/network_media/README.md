<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_network_media</h1>

<p align="center">
  <strong>Network media for Flutter apps, downloaded once and kept on the device under a budget.</strong>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/network_media/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/app#showing-images-from-the-network">Documentation</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/app">App side</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/services">Services side</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/foundation">Foundation</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

Images drawn with their blurhash while they load, and files streamed to the disk and tracked in an encrypted table. The app downloads and draws, the services list, count and delete, and both read the same storage.

> `fiber_network_media` is part of [Fiber](https://github.com/d-fiber/fiber). Its three packages come with `fiber_app` and `fiber_app_services`, and a Fiber app declares none of them.

## Features

- **Downloaded once.** An image is fetched the first time it is shown, then read from the device for the time to live you choose.
- **A budget, kept.** What is kept stays under a budget, and the media used least recently go first.
- **Blurhash while loading.** `NetworkImageView` draws the blurhash of an image until it arrives, then fades it in.
- **Any kind of media.** One table of entries for images, videos, sounds and documents, so a package can keep offline videos next to the images.
- **A storage screen.** The services count the files and the bytes of each kind and clear them, and what they delete is gone for the app too.

## Packages

| Package | pub.dev | What it does |
| --- | --- | --- |
| [`fiber_app_network_media`](https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/app) | [![pub package](https://img.shields.io/pub/v/fiber_app_network_media.svg)](https://pub.dev/packages/fiber_app_network_media) | The app side: images downloaded once, cached and drawn with their blurhash. |
| [`fiber_services_network_media`](https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/services) | [![pub package](https://img.shields.io/pub/v/fiber_services_network_media.svg)](https://pub.dev/packages/fiber_services_network_media) | The services side: what is stored, the room it takes and the deletions. |
| [`fiber_network_media`](https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/foundation) | [![pub package](https://img.shields.io/pub/v/fiber_network_media.svg)](https://pub.dev/packages/fiber_network_media) | The storage both sides share: the table of entries, the files and the eviction. |

## Installation

An app takes the two sides, which bring the foundation:

```sh
flutter pub add fiber_app_network_media fiber_services_network_media
```

## Quick start

```dart
import 'package:fiber_app_network_media/fiber_app_network_media.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  NetworkImageCache.initialize();
  runApp(
    MaterialApp(
      home: NetworkImageView(url: Uri.parse('https://example.com/owl.jpg'), height: 200),
    ),
  );
}
```

The files of the app side are not encrypted, so keep the images only the user may see in a store of your own.

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/app#showing-images-from-the-network) in the Fiber documentation.
- [fiber_app_network_media](https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/app) and its [example](https://github.com/d-fiber/fiber/blob/main/packages/shared/network_media/app/example/lib/main.dart): a time to live per image and a download the user starts, pauses and resumes.
- [fiber_services_network_media](https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/services) and its [example](https://github.com/d-fiber/fiber/blob/main/packages/shared/network_media/services/example/lib/main.dart): a storage screen that counts and clears the media of each kind.
- [fiber_network_media](https://github.com/d-fiber/fiber/tree/main/packages/shared/network_media/foundation) and its [example](https://github.com/d-fiber/fiber/blob/main/packages/shared/network_media/foundation/example/lib/main.dart): videos saved to watch offline under a budget.
- The API reference of each package on pub.dev: [app](https://pub.dev/documentation/fiber_app_network_media/latest/), [services](https://pub.dev/documentation/fiber_services_network_media/latest/), [foundation](https://pub.dev/documentation/fiber_network_media/latest/).

## Testing

Each package runs its tests from its own folder:

```sh
cd app && flutter test
```

The tests that measure time, frames or memory are tagged `performance` and skipped by default, because a busy machine changes what they measure. Run them on a quiet machine:

```sh
cd app && flutter test --run-skipped --tags performance
```

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/shared/network_media/LICENSE).
