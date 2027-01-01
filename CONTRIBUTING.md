# Contributing to Fiber

Every change reaches `main` through a pull request. Nobody pushes to `main`, not even
the maintainer, and only the maintainer merges.

## The flow

1. Start from an up-to-date `main`, on a short branch named after the change:
   `feat/json-unions`, `fix/daemon-probe`, `ci/protected-main`.
2. Commit with [Conventional Commits](https://www.conventionalcommits.org/):
   `feat: add a table option to fiber_database`, `fix(daemon): bound the wait of revalidate`.
3. Keep the branch up to date with `git rebase origin/main`, never with a merge, and
   push it with `git push --force-with-lease`.
4. Open a pull request against `main` and fill in the template.
5. The CI must pass: its last job, **CI passed**, is the one `main` requires. It runs, for
   each package, only what the change can break, as `.github/scripts/plan.py` decides
   from the path of each changed file. A change to `lib/` or `pubspec.yaml` runs every job
   of the package (format at 120 columns, analysis, tests on its lowest Dart and stable,
   coverage, lowest dependencies, pub.dev score, API docs, publish dry run, version and
   CHANGELOG), and the analysis, tests and coverage of each package that depends on it.
   A change to `test/`, `bin/`, `tool/` or `example/` only checks its package, and a
   README or CHANGELOG only runs its pub.dev checks. The run summary says why each
   package was picked, and `python3 .github/scripts/plan.py --base origin/main` prints the
   same plan locally. It also checks the rules between the packages, the scripts, the
   commits and the title of the pull request, and runs the example when `docs/`,
   `example/` or `tool/ci/` change. A push to `main` also tests on Flutter beta, unless a full run of
   its pull request tested the very same tree, in which case no package job runs again.
   When the CI of a pull request fails, one comment on it lists the failed jobs, and is
   updated on each run. A test that fails without a change gets the `flaky` tag, one
   retry from the `dart_test.yaml` of its package, and an issue labeled `flaky` that the
   test names; the tag goes once the test has passed 50 nightly runs in a row. Every morning, the
   Flake rate workflow lists in the issue "Flaky jobs in the CI of main" the jobs that failed and passed
   on the same commit of `main` for 2% of their commits or more over 15 days.
   While the repository variable `CI_MODE` is `light`, a pull request from this repository runs only
   the format, the analysis and the checks of the whole repository; every push to `main` and every
   night still run the full CI, a failure there opens the issue labeled `ci-main-broken`, and only a
   full run of `main` releases. Set `CI_MODE` to `full`, or delete it, to run the full CI on every
   pull request again; pull requests from forks always run it.
   [Continuous integration](https://fiber.tools/contributing/ci) explains each run in detail.
6. The maintainer reviews and squash-merges. The title of the pull request becomes the
   commit on `main`, so it follows the same format as a commit.

Contributors without write access work from a fork: push the branch there and open the
pull request from it.

## Working on the repositories

This repository holds the analyzer plugins, under `lints/`, the packages the umbrellas
are made of, under `packages/`, the services packages, under `services/`, and `fiber_app` and
`fiber_backend`, under `targets/`, with the docs, the example project and the checks between
the packages. The other packages still have a repository of their own:

| Repository | What it holds | Visibility |
| --- | --- | --- |
| `d-fiber/fiber_app_spec` | `fiber_app_spec`, the one description of the widgets, facets and theme parts that `fiber_app`, fiber forge and the command read | public |
| `d-fiber/fiber` | `lints/core` (fiber_lint), `lints/services` (fiber_services_lints), `lints/targets/app` (fiber_app_lints), `packages/` (the core packages, fiber_database and the shared features), `services/` (fiber_app_services, fiber_core_services, fiber_backend_services), `targets/app` (fiber_app, its DevTools app and its examples), `targets/backend` (fiber_backend), the docs, `example/`, `tool/ci`, `install` and `tool/dev` | public |

Each repository is cloned once, in a short folder named after what it holds. This one is
`hub`:

```
fiber/
  hub/              d-fiber/fiber
  spec/             d-fiber/fiber_app_spec
```

`tool/dev/clone.sh` clones the public others beside this one, in those folders, then writes
an uncommitted `pubspec_overrides.yaml` in each package that depends on another one, so a
change is seen everywhere at once:

```sh
bash tool/dev/clone.sh
```

Each package has its own releases and its own `CHANGELOG.md`. A change that spans
several packages of this repository is one pull request. A change that also spans
other repositories is one pull request in each, merged from the bottom up: the lints,
then `fiber_app` and `fiber_app_services`, then the tools of the team, each one taking the
new release of the ones below.

In the CI, a package of this repository that depends on another one uses its folder,
through a `pubspec_overrides.yaml` that `bash .github/scripts/packages.sh link <folder>`
writes, for the analysis, the tests and the coverage. The examples of `example/` and the
dependency audit do the same, following the path dependencies of an example such as its
`services` package, so a new major version is checked before it reaches pub.dev. The lowest dependencies, the
score and the publish dry run use the versions from pub.dev, as a published package
does. Run the same command to work on two of them at once on your machine.

`tool/ci/bin/check_all.dart` runs every `tool/ci/bin/check_*.dart` script: the license
header, no comments in YAML and JSON files nor in the native files of the plugins and
of the example apps (their platform folders and `.gitignore`; the files that Xcode and
the Flutter tool write again, such as `project.pbxproj`, are left out), no records,
versions that match their CHANGELOG, the rules of [Architecture](https://fiber.tools/docs/architecture)
and the docs site, over this repository. Each script also runs alone from `tool/ci`,
such as `dart run bin/check_layers.dart`.

The generated files are committed, and the CI fails when one is out of date. After a
change to a generator or to the example, write them again:

```sh
(cd example/services && dart run fiber_app_services:build)
for app in app desktop web; do
  (cd example/$app && dart run fiber_app:strings lib/src/common/strings/strings.csv)
  (cd example/$app && dart run fiber_app:assets && dart run fiber_app:build)
done
```

The services go first, since the screens of the three apps read `Services`.

## Running the CI locally

The CI runs on the Flutter version pinned as `FLUTTER_VERSION` in
`.github/workflows/ci.yml`. Install that version locally so the result matches the CI,
run `bash tool/dev/clone.sh` once, then run:

```sh
(cd tool/ci && dart run bin/check_all.dart)
(cd lints/services && dart analyze --fatal-infos . && dart test)
```

`tool/ci/bin/analyze_packages.dart` analyzes every package and every example as the CI
does, the examples of `fiber_app` and its DevTools app included, so a change that breaks a package it does not touch fails before the pull
request. It fetches the dependencies of each project first, those of the apps nested in
an example included, so it passes on a fresh checkout with no command to run by hand:
the generated files are committed, and the CI checks they are up to date.
`--package` keeps only the packages named:

```sh
dart run tool/ci/bin/analyze_packages.dart --package navigator_example
```

Each other package repository runs its own CI on its own pin of Flutter. To move to a
newer Flutter, move the pin of each repository, this one included.

## Changing the docs site

The site is published at [fiber.tools/docs](https://fiber.tools/docs), built from
`docs.json` and `docs/` on `main`: `docs.json` gives its tabs, its sidebar and its
redirects, and each MDX page of `docs/` is one of its pages. When a push to `main`
changes them, the `Docs site` workflow asks the site to publish them again.

The site is the documentation of Fiber. The README of a package only gives its pitch,
its limits, a short example and a link to its page. The notes for the maintainers, on
how each package is built, live in the
[Contributing](https://fiber.tools/docs/contributing) tab of the site,
one page per package such as `docs/contributing/app/fiber-app.mdx`, and no package
keeps a `doc/` folder. To change the documentation:

1. Edit the MDX pages of `docs/` directly. Each page starts with a frontmatter that has
   a `title` and a `description`. Link another page by its route, such as
   `/app/provider#testing`, and a file or a folder of the repository by its URL on
   GitHub, such as `https://github.com/d-fiber/fiber/blob/main/example/app/lib/main.dart`.
2. To add, move or remove a page, edit the `sidebar` of `docs.json` too: a route
   `/app/provider` is the file `docs/app/provider.mdx`, or `docs/app/provider/index.mdx`
   when other routes continue it. Its order there is the order of the site.
3. Validate from the root:

   ```sh
   dart run tool/ci/bin/check_docs.dart
   ```

   It fails when a page of `docs.json` has no file or a file of `docs/` no entry, when a
   tab or a redirect opens no page, when a frontmatter lacks its title or description,
   and when a link of a page, or a link to the site from a README or a Dart comment,
   opens no page, no heading or no file of the repository. `check_all.dart` and the CI
   run it too.

4. A `dart` block whose first line is `// file: <path>`, such as
   `// file: lib/src/tasks/task_service.dart`, is a complete file of a services package,
   and the rules of `fiber_app_services` check it. Write that line on every block a reader may
   copy as a whole file, and leave it out of a fragment or of a form shown as wrong. Check
   the pages from the root:

   ```sh
   dart run tool/ci/bin/analyze_docs.dart --page docs/services/index.mdx
   ```

   The complete files of each page become a services package of their own, with the
   pubspec and the analysis options of `example/services`, which the script builds and
   analyzes with `--fatal-infos`. Each diagnostic is printed at its line of the page. The
   CI runs it on every page.

To preview the site before pushing, with Node.js installed, run from the root:

```sh
npx @docs.page/cli preview
```

It opens `https://docs.page/preview` in the browser, which renders the local files and
reloads when they change: `docs.json` keeps the format of docs.page, so its preview
shows the pages and the sidebar of the site.

## Releasing

Each package is released on its own version, as its README and its CHANGELOG say: a
version with its section at the top of `CHANGELOG.md`, merged into `main`, then tagged
`<package>-v<version>`, such as `fiber_lint-v2.0.2`.

For a package of this repository, the tag and the publication follow the merge. Once
the CI of `main` passes, `.github/scripts/release.sh` tags each package whose version the
merge changed and that pub.dev does not have yet, then starts `publish.yml` on that tag.
`publish.yml` finds the folder of the package from its tag, publishes it to pub.dev from
the `pub.dev` environment with the OIDC token of GitHub Actions, then creates the GitHub
Release from its section of `CHANGELOG.md`. To publish a tag again, start
`publish.yml` on it from the Actions tab. The first version of a new package is
published by hand.

The `fiber` command is
released from a private repository, with the compiled `fiber` of each machine attached to
its GitHub Release. `fiber create` takes `fiber_app` and `fiber_app_services` from pub.dev at
the versions of `FiberPackage.version` in the command, so a release of one of them
reaches new projects within that constraint.

`tool/ci/bin/check_versions.dart` checks that every version has its
section in its CHANGELOG. This repository has no release of its own.
