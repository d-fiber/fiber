# Changelog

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
