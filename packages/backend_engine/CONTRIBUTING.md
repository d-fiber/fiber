# Contributing

This file explains how a change reaches `main`: its branch, its commits and the checks it passes. It also explains how to run the checks locally.

Do not report a vulnerability here. `SECURITY.md` explains how to report it privately.

## Branches and commits

Work lands on `main` through a pull request, merged by squash. The title of the pull request follows Conventional Commits, such as `fix: keep a NaN found in a set`, in 72 characters at most. Each commit follows the same rule. A breaking change is marked with a `!`, such as `feat!: ...`.

To release, bump the version in `pubspec.yaml` and put a section for that version at the top of `CHANGELOG.md`. Once the change is on `main`, the workflow tags `fiber_backend_engine-v<version>` and publishes it on pub.dev. The first version is published by hand. A release of this package that changes what `fiber_backend` or `fiber_backend_services` read is followed by a release of each of them.

## The license header

Every Dart file starts with the license header of Fiber, copied verbatim from `tool/ci/data/fiber_header.txt` at the root of the repository and followed by an empty line. Run `bash ../../.github/scripts/check_headers.sh packages/backend_engine` to check it. YAML and JSON files carry no comment.

## Analysis

Run `bash ../../.github/scripts/analyze.sh .` in this folder. It runs one `dart analyze --fatal-infos` per folder, so that the diagnostics of the analyzer plugins are never dropped.

## Tests

Some of the tests reach Postgres and Valkey. To start them, run `docker compose -f tool/dev/compose.yaml up -d --wait` in this folder. The workflow `ci.yml` of the repository starts the same stack. The tests read the addresses from the variables of `tool/dev/compose.env`:

```sh
set -a
. tool/dev/compose.env
set +a
```

Then run the checks from this folder:

```sh
bash ../../.github/scripts/packages.sh link packages/backend_engine
dart pub get
dart format --page-width 120 --set-exit-if-changed .
bash ../../.github/scripts/analyze.sh .
bash ../../.github/scripts/check_headers.sh packages/backend_engine
bash ../../.github/scripts/check_prebuilt.sh
dart test
```

`dart_test.yaml` runs the tests of the package one suite at a time, each compiled from source by the VM (`compilers: [source]`). The default compiler keeps one incremental compiler for every suite, and it reuses the binding of the engine compiled for an earlier suite without the variants that a later suite needs to pass typed data to a leaf call, so that suite fails with `No top-level method '#engineRespond#PTT'`. Each suite reads `.dart_tool/native_assets.yaml` when it starts, and every `dart run` or `dart test` in the package points that file at a copy of the engine it deletes when it exits. So run one `dart test` at a time in the package, and a test that needs a program of its own builds it with `buildExecutable` (`test/src/support/executable.dart`) rather than starting `dart run`.

### Coverage

The workflow measures the coverage of the hand-written lines twice:

- The Coverage job of fiber_backend_services runs the tests of both packages, measures fiber_backend_engine with them, and fails below 90 %, the minimum of services/backend. Most of the engine is exercised by those tests, through the public libraries.
- The Coverage job of this package runs only its own tests and fails below 64 %, set by `coverage_minimums` in `.github/scripts/packages.sh`. This floor is provisional: it started at 61 %, what these tests reached when the engine moved out of services/backend. A pull request that adds tests raises it to the new level, rounded down, until it reaches the default minimum ([#179](https://github.com/d-fiber/fiber/issues/179)).

To measure both from this folder, with the stack up:

```sh
dart test --coverage-path=coverage/lcov.info --coverage-package=fiber_backend_engine
(cd ../../services/backend && dart test --coverage-path=coverage/all.info --coverage-package=fiber_backend_services --coverage-package=fiber_backend_engine)
bash ../../.github/scripts/merge_coverage.sh coverage/handwritten.info . coverage/lcov.info
bash ../../.github/scripts/check_coverage.sh coverage/handwritten.info 64
bash ../../.github/scripts/merge_coverage.sh coverage/combined.info . coverage/lcov.info ../../services/backend/coverage/all.info
bash ../../.github/scripts/check_coverage.sh coverage/combined.info 90
```

## The engine

The package carries the compiled engine of scribe for five targets, in `native/prebuilt/<target>/`. Each target has a `manifest.json` with the library's size, its sha256, and the commit of the engine source it was built from.

- The build hook, `hook/build.dart`, gives the Dart build the library for the target, after checking it against its manifest.
- `check_prebuilt.sh` checks every library against its manifest.
- `native/ops.json` is the contract of the operations that the binding calls.
- `tool/engine/call_costs.dart` measures what each call across the boundary costs, and `tool/engine/burst_server.dart` is the server the burst test and the bench compile.

You can instead build the engine from a checkout of the engine source, which needs cargo. Set the checkout's path in the `pubspec.yaml` of the package that runs the build:

```yaml
hooks:
  user_defines:
    fiber_backend_engine:
      source: ../../core
```

## Comments and documentation

Every declaration carries a `///` comment, in prose, that says why to use it, what it does and how to call it. Test files carry none.
