# Contributing

This file explains how a change reaches `main`: its branch, its commits and the checks it passes. It also explains how to run the checks locally.

Do not report a vulnerability here. `SECURITY.md` explains how to report it privately.

## Branches and commits

Work lands on `main` through a pull request, merged by squash. The title of the pull request follows Conventional Commits, such as `fix: keep a NaN found in a set`, in 72 characters at most. Each commit follows the same rule. A breaking change is marked with a `!`, such as `feat!: ...`.

To release, bump the version in `pubspec.yaml` and put a section for that version at the top of `CHANGELOG.md`. Once the change is on `main`, the workflow tags `fiber_backend-v<version>` and publishes it on pub.dev. The first version is published by hand.

The package depends on `fiber_backend_engine`, never on `fiber_backend_services`: `check_backend_sides.dart` of `tool/ci` fails otherwise, for the dev dependencies too. The server reads the services of a project through `ServerServices`, and its tests hand it `FakeServerServices` (`test/src/support/fake_server_services.dart`). The tests of a server on real services live in the example backend, `example/backend` at the root of the repository. To take the engine from its folder, run `bash ../../.github/scripts/packages.sh link targets/backend`, which writes a `pubspec_overrides.yaml` that git ignores.

## The license header

Every Dart file starts with the license header of Fiber, copied verbatim from `tool/ci/data/fiber_header.txt` at the root of the repository and followed by an empty line. Run `bash ../../.github/scripts/check_headers.sh targets/backend` to check it. YAML and JSON files carry no comment.

## Analysis

Run `bash ../../.github/scripts/analyze.sh .` in this folder. Do not run a bare `dart analyze` at the root. A run over several roots, such as `lib` and `test` together, can drop the diagnostics of the analyzer plugins and still pass (d-fiber/fiber_lint#94). The script avoids this by running one `dart analyze --fatal-infos` per folder and per nested package. It also analyzes `tool/lints/backend_project`, a backend as a project writes one, which must analyze with no issue under `package:fiber_backend/lints.yaml`: run `dart pub get` in that folder first.

## Tests


Some of the tests reach Postgres, Valkey, an SMTP server, S3, Cloud Storage, SQS and Pub/Sub. To start them, run `docker compose -f tool/dev/compose.yaml up -d --wait` in this folder. The root CI starts the same stack and reads the addresses from `tool/dev/compose.env`. The tests read them from these variables:

```sh
export DATABASE_TEST_URL='postgres://backend_app:backend@localhost:55432/backend?sslmode=disable'
export VALKEY_TEST_URL='valkey://:backend@localhost:56379'
export SQS_TEST_URL='sqs://us-east-1?endpoint=http://localhost:59400&create=true'
export PUBSUB_TEST_URL='pubsub://fiber-test?emulator=localhost:59401&create=true'
export S3_TEST_URL='s3://backend:backend-secret@fiber-test?endpoint=http://127.0.0.1:59402'
export GCS_TEST_URL='gs://fiber-test?emulator=127.0.0.1:59403'
export SMTP_TEST_URL='smtp://tester:secret@localhost:59425'
export MAILPIT_TEST_URL='http://127.0.0.1:59426'
```

Then run the checks from this folder:

```sh
dart pub get
dart format --page-width 120 --set-exit-if-changed .
bash ../../.github/scripts/analyze.sh .
bash ../../.github/scripts/check_headers.sh targets/backend
dart test
```

`dart_test.yaml` runs the tests of the package one suite at a time, each compiled from source by the VM (`compilers: [source]`). The default compiler keeps one incremental compiler for every suite, and it reuses the binding of the engine compiled for an earlier suite without the variants that a later suite needs to pass typed data to a leaf call, so that suite fails with `No top-level method '#engineRespond#PTT'`. Each suite reads `.dart_tool/native_assets.yaml` when it starts, and every `dart run` or `dart test` in the package points that file at a copy of the engine it deletes when it exits. So run one `dart test` at a time in the package, and a test that needs a program of its own builds it with `buildExecutable` (`test/src/support/executable.dart`) rather than starting `dart run`.

### Coverage

The workflow measures the tests of the package and fails below its minimum, 90 %, set by `coverage_minimums` in `.github/scripts/packages.sh` at the root of the repository. The measure counts the code of this package only, not that of `fiber_backend_engine`.

- `coverage/lcov.info` holds every line.
- `coverage/handwritten.info` holds the hand-written lines.

To measure it locally:

```sh
dart test --coverage-path=coverage/lcov.info --coverage-package='^fiber_backend$'
awk '/^SF:/ { skip = ($0 ~ /\/gen\// || $0 ~ /\.g\.dart$/) } !skip' coverage/lcov.info > coverage/handwritten.info
bash ../../.github/scripts/check_coverage.sh coverage/handwritten.info 90
```
