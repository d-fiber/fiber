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
5. The CI must pass: its last job, **CI passed**, is the one `main` requires. It checks
   the rules between the packages over the clones of their repositories, analyzes and
   tests the example, and checks the scripts and the title of the pull request.
6. The maintainer reviews and squash-merges. The title of the pull request becomes the
   commit on `main`, so it follows the same format as a commit.

Contributors without write access work from a fork: push the branch there and open the
pull request from it.

## Working on the repositories

Fiber is split into one repository per package, and this one gathers the docs, the
example project and the checks between the packages:

| Repository | What it holds | Visibility |
| --- | --- | --- |
| `d-fiber/fiber_app` | `fiber_app`, its DevTools app and its examples | public |
| `d-fiber/fiber_app_lints` | `fiber_app_lints`, the analyzer plugin of the app | public |
| `d-fiber/fiber_services` | `fiber_services` and its example | public |
| `d-fiber/fiber_services_lints` | `fiber_services_lints`, the analyzer plugin of the services | public |
| `d-fiber/fiber_app_spec` | `fiber_app_spec`, the one description of the widgets, facets and theme parts that `fiber_app`, fiber forge and the command read | public |
| `d-fiber/fiber_cli` | the `fiber` command | private |
| `d-fiber/fiber_forge` | fiber forge: its sdk, its server, its services and its site | private |
| `d-fiber/fiber` | the docs, `example/`, `tool/ci`, `install` and `tool/dev` | private |

Each repository is cloned once, in a short folder named after what it holds, with the
two analyzer plugins under `lints/`. This one is `hub`:

```
fiber/
  hub/              d-fiber/fiber
  app/              d-fiber/fiber_app
  services/         d-fiber/fiber_services
  spec/             d-fiber/fiber_app_spec
  forge/            d-fiber/fiber_forge
  cli/              d-fiber/fiber_cli
  lints/
    app/            d-fiber/fiber_app_lints
    services/       d-fiber/fiber_services_lints
```

`tool/dev/clone.sh` clones the seven others beside this one, in those folders, then writes
an uncommitted `pubspec_overrides.yaml` in each package that depends on another one, so a
change is seen everywhere at once:

```sh
bash tool/dev/clone.sh
```

Each repository has its own CI, its own releases and its own `CHANGELOG.md`. A change
that spans several repositories is one pull request in each, merged from the bottom up:
the lints, then `fiber_app` and `fiber_services`, then `fiber_forge`, then `fiber_cli`,
then this repository, each one taking the new commit or tag of the ones below.

`tool/ci/bin/check_all.dart` runs every `tool/ci/bin/check_*.dart` script: the license
header, no comments in YAML and JSON files nor in the native files of the plugins and
of the example apps (their platform folders and `.gitignore`; the files that Xcode and
the Flutter tool write again, such as `project.pbxproj`, are left out), no records,
versions that match their CHANGELOG, the rules of [Architecture](https://docs.page/d-fiber/fiber/architecture)
and the docs site, over this repository and the clones of the six package repositories
beside it. Each script also runs alone from `tool/ci`,
such as `dart run bin/check_layers.dart`.

The generated files are committed, and the CI fails when one is out of date. After a
change to a generator or to the example, write them again:

```sh
(cd example/services && dart run fiber_services:build)
for app in app desktop web; do
  (cd example/$app && dart run fiber_app:strings lib/src/common/strings/strings.csv)
  (cd example/$app && dart run fiber_app:assets && dart run fiber_app:build)
done
```

The services go first, since the screens of the three apps read `Services`.

## Running the CI locally

The CI runs on the Flutter version pinned as `FLUTTER_VERSION` in
`.github/workflows/ci.yml`. Install that version locally so the result matches the CI,
clone the packages beside this repository with `bash tool/dev/clone.sh`, then run:

```sh
(cd tool/ci && dart run bin/check_all.dart)
(cd ../lints/services && dart analyze --fatal-infos . && dart test)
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

Each package repository runs its own CI on its own pin of Flutter. To move to a newer
Flutter, move the pin of each repository, this one included.

## Changing the docs site

[docs.page](https://use.docs.page) publishes the site from `docs.json` and `docs/` on
`main`, at `https://docs.page/d-fiber/fiber`, and only serves public
repositories: until this one is public, the site exists only as a local preview.

The site is the documentation of Fiber. The README of a package only gives its pitch,
its limits, a short example and a link to its page. The notes for the maintainers, on
how each package is built, live in the
[Contributing](https://docs.page/d-fiber/fiber/contributing) tab of the site,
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
   and the rules of `fiber_services` check it. Write that line on every block a reader may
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
reloads when they change. `npx @docs.page/cli check --external-links off` also checks
the pages with the rules of docs.page. Once pushed, a branch is shown at
`https://docs.page/d-fiber/fiber~<branch>` and a pull request at
`https://docs.page/d-fiber/fiber~<number>`.

## Releasing

Each package is released from its own repository, on its own version, as its README
and its CHANGELOG say: a version with its section at the top of `CHANGELOG.md`, merged
into `main`, then tagged `<package>-v<version>`, such as `fiber_cli-v1.1.0`. For `fiber_cli`, its CI creates the tag and the
GitHub Release, and `dart run tool/deliver.dart`, run by hand on the tag, attaches the
compiled `fiber` of each machine: the build hook of opaldb needs its private repository
and Rust, and each macOS target needs a Mac of its own processor. `fiber create` takes
`fiber_app` and `fiber_services` from pub.dev at the versions of `FiberPackage.version`
in fiber_cli, so a release of one of them reaches new projects within that constraint.

`tool/ci/bin/check_versions.dart` checks, over the clones, that every version has its
section in its CHANGELOG. This repository has no release of its own.
