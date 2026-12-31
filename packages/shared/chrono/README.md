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
  <strong>Automatic timing for Flutter apps: every service call measured on its own, with the call tree and the device context of the moment, kept on the device for 30 days at most.</strong>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/services/chrono">Documentation</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

> `fiber_chrono` is part of [Fiber](https://github.com/d-fiber/fiber). Its foundation and its services side come with `fiber_app_services`, and a Fiber app declares none of them.

## Features

- **No code in the services.** The code `fiber_app_services` generates times every call of a contract.
- **The context of the moment.** Each call keeps the network, the battery, the heat, the memory and the app version of that moment.
- **Read and clean up.** Between two dates, after or before a date, by service or method, the slowest, the failed, the offline ones; timings per method; deletion of any of them.
- **30 days at most.** Older calls are deleted on their own.

## Packages

| Package | Version | What it is |
|---|---|---|
| [`fiber_services_chrono`](https://github.com/d-fiber/fiber/tree/main/packages/shared/chrono/services) | [![pub package](https://img.shields.io/pub/v/fiber_services_chrono.svg)](https://pub.dev/packages/fiber_services_chrono) | The services side: `Chrono`, its reads, deletes and measures. |
| [`fiber_app_chrono`](https://github.com/d-fiber/fiber/tree/main/packages/shared/chrono/app) | [![pub package](https://img.shields.io/pub/v/fiber_app_chrono.svg)](https://pub.dev/packages/fiber_app_chrono) | The app side: the measures `fiber_app` writes. |
| [`fiber_chrono`](https://github.com/d-fiber/fiber/tree/main/packages/shared/chrono/foundation) | [![pub package](https://img.shields.io/pub/v/fiber_chrono.svg)](https://pub.dev/packages/fiber_chrono) | The table, the records, the device context and the hot path both sides build on. |

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/services/chrono) in the Fiber documentation.
The API reference of each package is on pub.dev: [services](https://pub.dev/documentation/fiber_services_chrono/latest/), [app](https://pub.dev/documentation/fiber_app_chrono/latest/), [foundation](https://pub.dev/documentation/fiber_chrono/latest/).

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/shared/chrono/LICENSE).
