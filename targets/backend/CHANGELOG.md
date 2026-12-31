# Changelog

## Unreleased

- The server reads the engine, the types of a request, the process, Valkey, the rate limits and the
  realtime families from fiber_backend_engine. `lints.yaml` includes
  `package:fiber_backend_engine/core_lints.yaml`.

## 1.0.1

- `package:fiber_backend/lints.yaml` includes `package:fiber_backend_services/core_lints.yaml` and the
  general rules of `fiber_lint`, in place of `package:fiber_backend_services/lints.yaml`. That file turns on
  `fiber_services_lints`, whose rules on the layout of a services package (`only_service_files_in_src`,
  `model_in_models_folder`, `service_private_constants`, ...) flagged the helpers a backend keeps in
  `lib/src/` for its routes, which have no service to go to. `tool/lints/backend_project`, a backend with
  such helpers, analyzes with no issue in CI.

## 1.0.0

- The routes and the server of scribe, moved out of fiber_backend_services 13.0.0 with their tests:
  `package:fiber_backend/server.dart` and `package:fiber_backend/http.dart` replace
  `package:fiber_backend_services/server.dart` and `http.dart`, with the same names.
- `package:fiber_backend/testing.dart` holds `TestRequestContext`, the matchers of a `Result`
  (`isOk`, `hasStatus`, ...), `expectBody`, `expectJsonBody` and `expectNotAllowedMethods`, and
  re-exports `package:fiber_backend_services/testing.dart`.
- `ServerBoot` is public, from `server.dart`, so a tool checks an environment the way the server reads it.
- `Request(connectionInfo:)` builds a request as if it arrived on a connection, so a test of a
  middleware that reads the remote address, such as a request from another machine, needs no network.
- `package:fiber_backend/lints.yaml` includes the analysis rules of fiber_backend_services.
- The package takes fiber_backend_services 13.0.0 by git, at the tag `fiber_backend_services-v13.0.0`.
