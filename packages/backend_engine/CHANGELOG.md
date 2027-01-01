# Changelog

## 1.0.1

* The internal functions that took two parameters or more, one of them positional, take them named, and an internal function with a single named parameter takes it positional, as `named_parameters_from_two` and `single_parameter_positional` ask. The public API does not change.

## 1.0.0

The first release. The engine of scribe and what fiber_backend and fiber_backend_services share on top
of it leave fiber_backend_services for this package, so that neither of the two depends on the other.

- The compiled engine for Linux (x64, arm64), macOS (x64, arm64) and Windows (x64), in
  `native/prebuilt/<target>/`, with the build hook that checks each library against its manifest.
  The key that compiles the engine from a checkout of its source is now
  `hooks: user_defines: fiber_backend_engine: source:`.
- `package:fiber_backend_engine/engine.dart`: the native server, the kit and the operations on the
  services the engine reaches.
- `package:fiber_backend_engine/fiber_backend_engine.dart`: the refusals, the callers, the scope of a
  request, the values, the pagination and the models; the environment, the journal, the trace and
  the metrics; the client of Valkey; the rate limits; the realtime families, their topics and their
  presence.
- `ServerServices`, what the server of fiber_backend needs of the services of a project: their start
  and their stop, the crons stopped before the server drains, the callers an access token proves, and
  the uploads sent in parts (`ResumableUploads`). fiber_backend_services implements it.
- `package:fiber_backend_engine/testing.dart`: `FixedClock` and `LogRecorder`.
- `package:fiber_backend_engine/core_lints.yaml`: the analysis rules fiber_backend and
  fiber_backend_services build on.
