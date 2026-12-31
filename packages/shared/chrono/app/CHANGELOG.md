## 1.2.1

* The repository and issue tracker links on pub.dev point at the monorepo, where the package now lives, and the README follows the layout of the Fiber packages. No code changes.

## 1.2.0

* Requires `fiber_chrono` 4.0.0, its latest version, and tests with `fiber_database` 4.0.2. The API of `ChronoWriter` is unchanged.
* Analyzed with `fiber_lint` 2.0.2 as its only plugin, its rules on by default.

## 1.1.1

* Requires `fiber_chrono` 3.0.1 or later, its latest version.

## 1.1.0

* Requires `fiber_chrono` 3.0.0 or later, its latest version, and tests with `fiber_database` 3.1.0. The API of `ChronoWriter` is unchanged.

## 1.0.2

* Requires `fiber_chrono` 2.0.2 or later, its latest version. The API is unchanged.

## 1.0.1

* Requires `fiber_chrono` 2.0.1 or later, its latest version, and tests with `fiber_database` 2.0.1. The API is unchanged.

## 1.0.0

* Adds `ChronoWriter`, which writes the measures of `fiber_app` (`measure`, `measureAsync`) and can neither read nor delete them.
