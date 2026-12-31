<p align="center">
  <a href="https://github.com/d-fiber/fiber">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-white.png">
      <img src="https://raw.githubusercontent.com/d-fiber/fiber/main/docs/assets/brand/fiber-dark.png" alt="Fiber" width="220">
    </picture>
  </a>
</p>

<h1 align="center">fiber_backend_engine</h1>

<p align="center">
  <strong>The compiled engine of scribe, and what the routes and the services of a backend share on top of it.</strong>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/backend_engine/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/backend_engine/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/d-fiber/fiber/blob/main/packages/backend_engine/CONTRIBUTING.md">Contributing</a> ·
  <a href="https://github.com/d-fiber/fiber">Fiber</a>
</p>

The engine of scribe is a server and a runtime written in Rust, compiled for each target and called from Dart. This package carries it, with what `fiber_backend` and `fiber_backend_services` both read: the refusals, the callers and the scope of a request, the environment, the journal, the trace and the metrics, the client of Valkey, the rate limits and the realtime families.

> `fiber_backend_engine` is part of [Fiber](https://github.com/d-fiber/fiber). A scribe project gets it through `fiber_backend` and `fiber_backend_services` and does not declare it.

`fiber_backend` builds the routes and the server on it, and `fiber_backend_services` the services and their capabilities. Neither of the two depends on the other: they meet here, and in the code `scribe generate` writes for a project.

## The engine on board

The compiled library ships for Linux (x64, arm64), macOS (x64, arm64) and Windows (x64), in `native/prebuilt/<target>/`, each beside a `manifest.json` with its size and its sha256. The build hook hands the Dart build the library of the target after checking it against its manifest, so a machine that builds a project needs neither Rust, nor the network, nor the source of the engine.

## Libraries

| Import | What it brings |
| --- | --- |
| `package:fiber_backend_engine/fiber_backend_engine.dart` | the types of a request, the process, Valkey, the rate limits and the realtime families |
| `package:fiber_backend_engine/engine.dart` | the native HTTP server |
| `package:fiber_backend_engine/kit.dart` | the work every host language computes the same way, in Rust |
| `package:fiber_backend_engine/operations.dart` | the operations of the engine on Postgres, Valkey and the checks before a route |
| `package:fiber_backend_engine/testing.dart` | `FixedClock`, `LogRecorder` and the transport of the realtime bus |
| `package:fiber_backend_engine/core_lints.yaml` | the analysis rules `fiber_backend` and `fiber_backend_services` build on |

A route reads these types through `package:fiber_backend/server.dart`, and a service through `package:fiber_backend_services/fiber_backend_services.dart`.

## License

Copyright (C) 2026 Fiber. All rights reserved. fiber_backend_engine is proprietary: using, copying or redistributing it needs the written permission of Fiber. The terms are in [LICENSE](https://github.com/d-fiber/fiber/blob/main/packages/backend_engine/LICENSE).
