<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_services_lints</h1>

<p align="center">
  <strong>The analyzer plugin of the services side of Fiber, with a quick fix for most of its rules.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_services_lints"><img src="https://img.shields.io/pub/v/fiber_services_lints.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/fiber_services_lints/score"><img src="https://img.shields.io/pub/points/fiber_services_lints" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/lints/services/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://docs.page/d-fiber/fiber/tooling/services-lints">Documentation</a> ·
  <a href="https://pub.dev/documentation/fiber_services_lints/latest/">API reference</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/lints/services/example/example.md">Example</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/lints/services/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

It reports, in `dart analyze` and in your editor, code of a services package that breaks the rules of Fiber. The rules shared with the app side come from [fiber_lint](https://pub.dev/packages/fiber_lint).

> `fiber_services_lints` is part of [Fiber](https://github.com/d-fiber/fiber). A Fiber app gets it through `fiber_app_services`, whose `lints.yaml` turns it on, and does not declare it.

## Features

- **One file per service.** A service lives in a file named after its contract, `clock_service.dart` for `ClockService`, with its implementation right below it and its helpers at the bottom; `lib/src/` holds nothing else, and its constants and enums stay in that file.
- **A contract the app can trust.** It only holds models of `lib/models/`, other contracts and read-only `Observable<T>` values, and `lib/services.dart` never exports an implementation.
- **Overrides that orchestrate.** An override of a service only calls the methods of its extension, each named after what it does: `initializeDatabase()`, `logLoaded()`, `listenToNetwork()`.
- **Subscriptions kept only when they restart.** A `listenTo` method holds one subscription. Called once from `initialize()`, it keeps no field; when it can run again, it keeps its subscription in a nullable `_<what>Sub` field at the bottom of the class and cancels the previous one first.
- **Work at start in its place.** `initialize()` sets every `late` field, and a service that only runs work once at start is an `@Initialize()` function of `lib/init.dart`.
- **Jobs that belong to their service.** A job lives in the file of the service that adds it through `jobs`, reads that service with `context.service`, keeps only fields the queue stores, and a background task reaches nothing of the main isolate.
- **Typed logs.** A service writes only the messages of its `@Log` group, `log.payment.paying(amountCents: 300)`, never a free text.
- **Typed analytics.** A service sends only the events of its `@Analytics` group, `analytika.payment.succeeded(amountCents: 300)`, never through the `Analytika` facade, and an event keeps counts, choices and flags, never a text nor a name that points at a person.
- **Names that tell the owner.** A preference belongs to the service that reads it, and log groups and analytics events are named after their owner.
- **No silencing.** `no_fiber_ignore` reports an `// ignore:` of a rule of the plugin.

## Installation

You never declare this package: it comes with [fiber_app_services](https://pub.dev/packages/fiber_app_services). The `analysis_options.yaml` of your services package starts with one line:

```yaml
include: package:fiber_app_services/lints.yaml
```

The services of an app on `fiber_app_services` include `package:fiber_app_services/lints.yaml`, and those of a scribe server on `fiber_backend_services` include `package:fiber_backend_services/lints.yaml`. Both packages export `@Service` and `ServiceImpl` from `fiber_core_services`; a service is read as one of a scribe server when its library imports `fiber_backend_services`.

List no other plugin next to it, fiber_lint included: this plugin already registers the rules of fiber_lint, and when two plugins depend on versions of fiber_lint that disagree, none of them runs and `dart analyze` says nothing.

## Quick start

After the first `pub get`, restart the analysis server once so it loads the plugin. A service whose contract hands out its mutable observable:

```dart
@Service()
final class SyncServiceImpl extends ServiceImpl implements SyncService {
  final ObservableBoolean _isSyncing = ObservableBoolean();

  @override
  Observable<bool> get isSyncing => _isSyncing;
}
```

`dart analyze` reports `read_only_observable_from_service` on `_isSyncing`. `dart run fiber_app_services:fix` writes its fix, a view the app can only read:

```dart
  @override
  Observable<bool> get isSyncing => _isSyncing.observable();
}
```

## Documentation

- [Guide](https://docs.page/d-fiber/fiber/tooling/services-lints) in the Fiber documentation.
- [Example](https://github.com/d-fiber/fiber/blob/main/lints/services/example/example.md) for a service reported by the rules and fixed.
- [Changelog](https://github.com/d-fiber/fiber/blob/main/lints/services/CHANGELOG.md) for every rule and the changes of each version.
- [API reference](https://pub.dev/documentation/fiber_services_lints/latest/) for `servicesLints`, which the fix command applies.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/lints/services/LICENSE).
