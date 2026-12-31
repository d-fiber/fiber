## 2.1.1

* The repository and issue tracker links on pub.dev point at the monorepo, where the package now lives, and the README follows the layout of the Fiber packages. No code changes.

## 2.1.0

* Requires `fiber_blackbox` 4.0.0, its latest version, and tests with `fiber_database` 4.0.2. The API of `BlackboxWriter` is unchanged.
* Analyzed with `fiber_lint` 2.0.2 as its only plugin, its rules on by default.

## 2.0.1

* Requires `fiber_blackbox` 3.0.1 or later, its latest version.

## 2.0.0

### Breaking changes

* `BlackboxWriter.record` takes its error by name, as every function of two parameters or more does: write `BlackboxWriter.instance.record(error: error, stackTrace: stackTrace)`.

| Removed | Replacement |
|---|---|
| `BlackboxWriter.instance.record(error, stackTrace:)` | `BlackboxWriter.instance.record(error: error, stackTrace:)` |

### Dependencies

* Requires `fiber_blackbox` 3.0.0 or later, its latest version, and tests with `fiber_database` 3.1.0.

## 1.0.3

* Requires `fiber_blackbox` 2.0.2 or later, its latest version. The API is unchanged.

## 1.0.2

* Requires `fiber_blackbox` 2.0.1 or later, its latest version, and tests with `fiber_database` 2.0.1. The API is unchanged.

## 1.0.1

* Requires `fiber_blackbox` 1.0.1 and `fiber_database` 1.2.2 or later, their latest versions.

## 1.0.0

* Adds `BlackboxWriter`, which writes the errors `fiber_app` catches and can neither read nor delete them.
