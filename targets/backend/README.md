<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_backend</h1>

<p align="center">
  <strong>The routes of a scribe project and the server that serves them, on the engine of fiber_backend_engine.</strong>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/targets/backend/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber/blob/main/targets/backend/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/targets/backend/CONTRIBUTING.md">Contributing</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

The routes live in `backend/lib/`, one file per path. `scribe dev` and `scribe build` generate the server that puts them together and starts it, on the engine of scribe that [fiber_backend_engine](https://github.com/d-fiber/fiber/tree/main/packages/backend_engine) carries. The services and the capabilities the routes read live in the services package of the project, on [fiber_backend_services](https://github.com/d-fiber/fiber/tree/main/services/backend). The two packages never depend on each other: the server reads the services through the `ServerServices` of fiber_backend_engine, and the generated server hands it the `Services.server()` of the project.

> `fiber_backend` is part of [Fiber](https://github.com/d-fiber/fiber). It is the route side of a Fiber backend, on the services of [fiber_backend_services](https://github.com/d-fiber/fiber/tree/main/services/backend).

## Features

- **Routes as files.** Each file of `backend/lib/` answers one path, and each HTTP method is a class: `Get`, `Post` and the others, up to `Subscription`. A route returns a `Result`, such as `Ok`.
- **Middlewares per folder.** A middleware wraps every route of its folder. Authentication, WebSockets and subscriptions sit next to the HTTP routes.
- **One server for development and production.** `ScribeServer` runs in place with hot reload under `scribe dev`, and on one isolate per core behind one port in production, with health checks and metrics.
- **Doubles for tests.** `package:fiber_backend/testing.dart` calls a route without a server, and matches its `Result`.

## Installation

The package is not on pub.dev. A project takes it by git, at a tag `fiber_backend-v<version>` of this repository, from its `targets/backend` folder:

```yaml
dependencies:
  fiber_backend:
    git:
      url: https://github.com/d-fiber/fiber.git
      path: targets/backend
      ref: fiber_backend-v<version>
```

## Quick start

```dart
// backend/lib/hello/[name].dart
import 'package:fiber_backend/server.dart';

class HelloGet extends Get<void> {
  @override
  Future<Result> call(RequestContext<void> context) async {
    return Ok(value: {'hello': context.param('name')});
  }
}
```

| Import | What it brings |
| --- | --- |
| `package:fiber_backend/server.dart` | the routes and the server in one import, with the types, the process and the realtime of fiber_backend_engine |
| `package:fiber_backend/http.dart` | what a route receives and answers, the router, the middlewares, the authentication, the WebSockets and `serve` |
| `package:fiber_backend/testing.dart` | `TestRequestContext`, the matchers of a `Result`, `package:test` and the doubles of `package:fiber_backend_engine/testing.dart` |
| `package:fiber_backend/lints.yaml` | the analysis rules of a backend package: the general rules of fiber_lint, without those of the layout of a services package |

## Documentation

- The guide is the Routes page of the scribe documentation.
- [CHANGELOG.md](https://github.com/d-fiber/fiber/blob/main/targets/backend/CHANGELOG.md) lists what each release brings.

## Contributing

Issues and pull requests go to [d-fiber/fiber](https://github.com/d-fiber/fiber), as [CONTRIBUTING.md](https://github.com/d-fiber/fiber/blob/main/targets/backend/CONTRIBUTING.md) explains. Report a vulnerability privately, as [SECURITY.md](https://github.com/d-fiber/fiber/blob/main/SECURITY.md) explains.

## License

Copyright (C) 2026 Fiber. All rights reserved. fiber_backend is proprietary: using, copying or redistributing it needs the written permission of Fiber. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/targets/backend/LICENSE).
