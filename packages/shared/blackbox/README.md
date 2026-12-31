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
  <strong>Automatic crash capture for Flutter apps: Dart, Flutter, isolate and native crashes, each with the service call it came from and the device context of the moment, kept on the device for 30 days at most.</strong>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/services/blackbox">Documentation</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

> `fiber_blackbox` is part of [Fiber](https://github.com/d-fiber/fiber). Its foundation and its services side come with `fiber_app_services`, and a Fiber app declares none of them.

## Features

- **Nothing to write.** Every error nothing caught is kept: of Dart, of Flutter, of a background isolate, and the native crashes, read at the next launch.
- **The call and the device.** Each crash names the service call it went out of and keeps the network, the battery, the memory and the app version of that moment.
- **Read and clean up.** Between two dates, after or before a date, by kind, type or service call, the fatal ones, the offline ones; grouped by type; deletion of any of them.
- **30 days at most.** Older crashes are deleted on their own.

## Packages

| Package | Version | What it is |
|---|---|---|
| [`fiber_services_blackbox`](https://github.com/d-fiber/fiber/tree/main/packages/shared/blackbox/services) | [![pub package](https://img.shields.io/pub/v/fiber_services_blackbox.svg)](https://pub.dev/packages/fiber_services_blackbox) | The services side: `Blackbox`, its reads and deletes. |
| [`fiber_app_blackbox`](https://github.com/d-fiber/fiber/tree/main/packages/shared/blackbox/app) | [![pub package](https://img.shields.io/pub/v/fiber_app_blackbox.svg)](https://pub.dev/packages/fiber_app_blackbox) | The app side: the errors `fiber_app` writes. |
| [`fiber_blackbox`](https://github.com/d-fiber/fiber/tree/main/packages/shared/blackbox/foundation) | [![pub package](https://img.shields.io/pub/v/fiber_blackbox.svg)](https://pub.dev/packages/fiber_blackbox) | The table, the records and the capture both sides build on. |

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/services/blackbox) in the Fiber documentation.
The API reference of each package is on pub.dev: [services](https://pub.dev/documentation/fiber_services_blackbox/latest/), [app](https://pub.dev/documentation/fiber_app_blackbox/latest/), [foundation](https://pub.dev/documentation/fiber_blackbox/latest/).

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/shared/blackbox/LICENSE).
