<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_app_services</h1>

<p align="center">
  <strong>The services side of a Fiber app in one dependency.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_app_services"><img src="https://img.shields.io/pub/v/fiber_app_services.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_app_services/score"><img src="https://img.shields.io/pub/points/fiber_app_services" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/services/app/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/services">Documentation</a> ·
  <a href="https://pub.dev/documentation/fiber_app_services/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/services/app/example">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/services/app/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber/tree/main/targets/app">fiber_app</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

Services created from your `@Service` classes, typed preferences, a persistent job queue, the device, and the commands and test doubles that go with them. `fiber_app_services` is the only dependency of the services package of a Fiber project. The Flutter app never imports it: it depends on [fiber_app](https://pub.dev/packages/fiber_app) and reads your services through your services package.

> `fiber_app_services` is part of [Fiber](https://github.com/d-fiber/fiber). It is the services side of a Fiber app and always comes with its sibling, [fiber_app](https://pub.dev/packages/fiber_app).

|             | Android | iOS   | Linux | macOS  | Web | Windows |
|-------------|---------|-------|-------|--------|-----|---------|
| **Support** | SDK 24+ | 13.0+ | Any   | 10.15+ | Any | Any     |

## Features

- **Services in order.** Each `@Service` class is created after the services its constructor needs, and reached through one typed getter.
- **Setup before the services.** The `@Initialize()` functions of `lib/init.dart` run first, in order, once the logs and the preferences are ready.
- **Typed preferences.** Booleans, numbers, texts, dates, enums and objects, each with a nullable variant, encrypted when you ask.
- **A persistent job queue.** `@Job` tasks with retries, requirements, dependencies, unique keys, periodic runs, background isolates and system wakes, which a service adds through `jobs`: `jobs.backup.uploadBackup.add(task: UploadBackup(name))`.
- **Events between services.** An `@Event` class is sent by the service of its file and listened to by any other, in memory and in order: `events.payments.paymentSucceeded.send(PaymentSucceeded(orderId: orderId))`.
- **Typed analytics.** An `@Analytics` group lists the events of a service, each a `@Track()` method, which the service sends and counts through `analytika`: `analytika.payment.succeeded(amountCents: 1200)`, `analytika.payment.succeeded.count`. A test reads what was sent with `Services.analytika.payment.succeeded.sent`.
- **The device.** Network, battery, memory, window, storage, thermal state and accessibility settings, read by native code on each platform.
- **Tests in memory.** `FiberServices.startForTest()` starts everything on an in-memory database and key store in one line, and `Services.register` puts a fake behind a service.

## Installation

Add `fiber_app_services` from pub.dev to the services package of the project, next to the `fiber_app` of its apps:

```sh
flutter pub add fiber_app_services
```

The `analysis_options.yaml` of the services package turns on the rules of [fiber_services_lints](https://pub.dev/packages/fiber_services_lints):

```yaml
include: package:fiber_app_services/lints.yaml
```

## Quick start

```dart
import 'package:fiber_app_services/fiber_app_services.dart';

abstract interface class GreetingService {
  String greet(String name);
}

@Service()
final class GreetingServiceImpl extends ServiceImpl implements GreetingService {
  final PreferenceStringOrNull _lastName = PreferenceStringOrNull('last_name');

  @override
  Future<void> initialize() async => _lastName.set(_lastName.value ?? 'world');

  @override
  String greet(String name) => 'Hello, $name';
}
```

A service sets itself up in `initialize()`, which the services run once, in order, and reads `isInitialized` to know it is ready. A service that is read before it is set up throws a `NotInitializedError`.

`dart run fiber_app_services:build` writes `FiberServices` and `Services`, through which the app reads the service. On Android and iOS, the system wakes the app for its background jobs, `@Job(name: 'x', isBackground: true)`, even closed; elsewhere the jobs run while the app is open. iOS needs one line in `AppDelegate` and two keys in `Info.plist`, which `dart run fiber_app_services:fix` adds. On the web the database and the encrypted preferences are kept unencrypted.

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/services), with a page for [the shape of a service](https://docs.page/d-fiber/fiber/services/shape), the [events](https://docs.page/d-fiber/fiber/services/events) and the [permissions](https://docs.page/d-fiber/fiber/services/permissions).
- [API reference](https://pub.dev/documentation/fiber_app_services/latest/) for every class and command.
- [Example](https://github.com/d-fiber/fiber/tree/main/services/app/example) for three small services, a few preferences, the device, a few jobs and a page of preferences.
- [Changelog](https://github.com/d-fiber/fiber/blob/main/services/app/CHANGELOG.md) for everything the package offers and the changes of each version.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/services/app/LICENSE).
