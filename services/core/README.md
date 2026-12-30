<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_core_services</h1>

<p align="center">
  <strong>The services core shared by the app and the backend of a Fiber program, in pure Dart.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_core_services"><img src="https://img.shields.io/pub/v/fiber_core_services.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_core_services/score"><img src="https://img.shields.io/pub/points/fiber_core_services" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/services/core/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/services/service-core">Documentation</a> ·
  <a href="https://pub.dev/documentation/fiber_core_services/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/services/core/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

The services of a Fiber program, shared by the app and the backend: the `@Service` annotation, `ServiceImpl`, the base of every service, and the scope that creates the services in order and disposes of them in the reverse order.

> `fiber_core_services` is part of [Fiber](https://github.com/d-fiber/fiber). A Fiber program gets it through `fiber_app_services` or `fiber_backend_services` and does not declare it.

It comes with:

- [`fiber_app_services`](https://pub.dev/packages/fiber_app_services), for a Flutter app, whose builder writes the `Services` of the app;
- `fiber_backend_services`, for a server, whose `Services` `scribe generate` writes.

Both export what a service is written with, so a service reads the same on both sides.

## A service

```dart
import 'package:fiber_app_services/fiber_app_services.dart'; // or fiber_backend_services

abstract interface class RateService {
  double rateOf(String currency);
}

@Service()
final class RateServiceImpl extends ServiceImpl implements RateService {
  final Map<String, double> _rates = {};
  Timer? _refresh;

  @override
  double rateOf(String currency) => _rates[currency] ?? 1;

  @override
  Future<void> initialize() async {
    await _load();
    _refresh = Timer.periodic(const Duration(hours: 1), (_) => _load());
  }

  @override
  void dispose() => _refresh?.cancel();
}
```

- `initialize()` runs once, before anything reads the service. The services it needs are ready before it runs.
- `isInitialized` is `true` once it completed, and `false` again once the services are disposed of.
- `dispose()` runs when `Services.dispose()` stops the services. The last service created is disposed of first, so a service can still use the services it needs while it releases.

`@Service()` options:

| Option | Effect |
| --- | --- |
| `name` | the getter in `Services`, in snake_case |
| `isLazy` | created on the first read of its getter |
| `order` | starts before (smaller) or after (larger) the services that do not need it |
| `isInternal` | no getter, only given to the services that need it |
| `isTraced` | each call timed, where the generator times calls |

## Generated code

`package:fiber_core_services/generated.dart` holds what the generated `Services` is made of: a `ServiceScope` and one `ServiceSlot` per service. Only generators and generated code import it.

```dart
abstract final class Services {
  static final ServiceScope _scope = ServiceScope();
  static final ServiceSlot<RateService> _rate = _scope.slot();

  static Future<void> initialize() => _scope.initialize(() async {
    final $rate = RateServiceImpl();
    await _rate.start(service: $rate, implementation: $rate);
  });

  static Future<void> dispose() => _scope.dispose();

  static RateService get rate => _rate.service;
}
```

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/services/service-core) in the Fiber documentation.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/services/core/LICENSE).
