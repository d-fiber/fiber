# Contributing

This file explains how a change reaches `main`: its branch, its commits and the checks it passes.

Do not report a vulnerability here. `SECURITY.md` explains how to report it privately.

## Branches and commits

Work lands on `main` through a pull request, merged by squash. The title of the pull request follows Conventional Commits, such as `fix: keep a NaN found in a set`, in 72 characters at most. Each commit follows the same rule. A breaking change is marked with a `!`, such as `feat!: ...`.

To release, bump the version in `pubspec.yaml` and put a section for that version at the top of `CHANGELOG.md`. Once the change is on `main`, the workflow tags `fiber_core_services-v<version>` and publishes it on pub.dev. The first version is published by hand.

This package is the base of `fiber_app_services` and `fiber_backend_services`. A breaking change here is a major version, and both packages move to it.

## The license header

Every Dart file starts with the license header of Fiber, copied verbatim from `tool/ci/data/fiber_header.txt` at the root of the repository and followed by an empty line. Run `bash ../../.github/scripts/check_headers.sh services/core` to check it. YAML and JSON files carry no comment.

## Checks

```sh
dart pub get
dart format --page-width 120 --set-exit-if-changed .
bash ../../.github/scripts/analyze.sh .
bash ../../.github/scripts/check_headers.sh services/core
dart test --coverage-path=coverage/lcov.info --coverage-package=fiber_core_services
bash ../../.github/scripts/check_coverage.sh coverage/lcov.info 95
dart doc --validate-links --output /tmp/fiber_core_services_doc
dart pub publish --dry-run
```

Run `bash ../../.github/scripts/analyze.sh .`, not a bare `dart analyze`: a run over several roots can drop the diagnostics of the analyzer plugins and still pass (d-fiber/fiber_lint#94).

Tests follow Arrange / Act / Assert, and the package itself depends on nothing but `fiber_observable` and `meta`: no Flutter, so that a server uses it.
