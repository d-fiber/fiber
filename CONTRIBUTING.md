# Contributing to Fiber

Every change reaches `main` through a pull request. Nobody pushes to `main`, not even
the maintainer, and only the maintainer merges.

## The flow

1. Start from an up-to-date `main`, on a short branch named after the change:
   `feat/json-unions`, `fix/daemon-probe`, `ci/protected-main`.
2. Commit with [Conventional Commits](https://www.conventionalcommits.org/):
   `feat: add unions to fiber_json`, `fix(daemon): bound the wait of revalidate`.
3. Keep the branch up to date with `git rebase origin/main`, never with a merge, and
   push it with `git push --force-with-lease`.
4. Open a pull request against `main` and fill in the template.
5. The CI must pass: its last job, **CI result**, is the one `main` requires. It checks
   the repository rules, then analyzes, tests and builds every package the change
   touches, along with the packages that depend on them.
6. The maintainer reviews and squash-merges. The title of the pull request becomes the
   commit on `main`, so it follows the same format as a commit.

Contributors without write access work from a fork: push the branch there and open the
pull request from it.

## Running the CI locally

The CI runs on the Flutter version pinned as the default of `flutter-version` in
`.github/actions/setup-flutter/action.yml`. Install that version locally so the result
matches the CI:

```sh
dart run tool/ci/bin/check_all.dart
cd packages/core/parity && dart analyze . && dart test
```

Once a week, the CI also runs every package on the latest stable Flutter. When that run
fails while the pinned one passes, the next Flutter release breaks something: fix it,
then move the pin in `.github/actions/setup-flutter/action.yml`.
