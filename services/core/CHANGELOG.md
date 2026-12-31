# Changelog

## 1.0.1

- The repository and issue tracker links on pub.dev point at the monorepo, where the package now lives, and the README follows the layout of the Fiber packages. No code changes.

## 1.0.0

- First version: what `fiber_app_services` and `fiber_backend_services` share, taken out of both.
- `@Service` with `name`, `isLazy`, `order`, `isInternal` and `isTraced`.
- `ServiceImpl`, the base of every service: `initialize()`, `isInitialized` and `dispose()`, with a `const` constructor.
- `ServiceSetupError` and its errors: `ServiceCycleError`, `ServiceAlreadyRegisteredError`, `ServiceNotRegistrableError`.
- `package:fiber_core_services/generated.dart` for generated code: `ServiceScope`, which disposes of the services the last held first, `ServiceSlot`, `ScopeHooks`, `release()` and the callbacks.
