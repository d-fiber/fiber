#!/usr/bin/env python3
"""Plans the package jobs of ci.yml from the impact of a change.

    plan.py --base <sha> --head <sha> [--push] [--format json|text|summary]
    plan.py --files <path>... [--format text]
    plan.py --full

Each changed file goes to the package that holds it, then gets a class from its path in that package:

    api       lib/, pubspec.yaml, the native folders, and any file listed nowhere below: the package runs every job,
              and its dependents are analyzed and tested
    tests     test/, dart_test.yaml, integration_test/, .fixtures/, .corpus/, bin/, tool/: the analysis and the tests
              of the package only
    example   example/: the analysis and the tests of the package, and its pub.dev checks
    devtools  devtools/: the analysis and the tests of the package
    docs      the Markdown files, LICENSE, doc/, dartdoc_options.yaml: the pub.dev checks of the package only (score,
              API documentation, publish dry run, version and changelog)

A dependent lists the changed package in its dependencies, which carries the change on to its own dependents, or in
its dev_dependencies, which does not. A change to an analyzer plugin, a package that depends on analysis_server_plugin,
only reaches the analysis of the dependents that are no plugin themselves: they run the plugin of pub.dev, and read
only the lint files of the repository through their includes. A file of a pub workspace root reaches every member.

Outside the packages, the files the workflow reads rerun everything; docs/, docs.json, example/ and tool/ci/ run the
Example job; the scripts of the checks that always run, the Markdown files, install and tool/dev/ run no package job.
An unknown file reruns everything, as does a change with no previous commit to compare with.
"""

from __future__ import annotations

import argparse
import json
import os
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent

API, TESTS, EXAMPLE, DEVTOOLS, DOCS = "api", "tests", "example", "devtools", "docs"

TESTS_FOLDERS = ("test", "integration_test", ".fixtures", ".corpus", "bin", "tool")
TESTS_FILES = ("dart_test.yaml",)
DOCS_FOLDERS = ("doc",)
DOCS_FILES = ("LICENSE", "dartdoc_options.yaml")

EVERYTHING, NOTHING, RELEASE_CHECK = "everything", "nothing", "release-check"

GITHUB_FILES = {
    ".github/workflows/publish.yml": RELEASE_CHECK,
    ".github/workflows/pull_request_authors.yml": NOTHING,
    ".github/workflows/ci_failure_comment.yml": NOTHING,
    ".github/workflows/flake_rate.yml": NOTHING,
    ".github/scripts/flake_rate.py": NOTHING,
    ".github/scripts/flake_rate_test.py": NOTHING,
    ".github/scripts/check_release.sh": RELEASE_CHECK,
    ".github/scripts/release.sh": RELEASE_CHECK,
    ".github/scripts/check_title.sh": NOTHING,
    ".github/scripts/check_commits.sh": NOTHING,
    ".github/scripts/check_private_names.py": NOTHING,
    ".github/scripts/check_private_names_test.py": NOTHING,
    ".github/dependabot.yml": NOTHING,
    ".github/CODEOWNERS": NOTHING,
    ".github/pull_request_template.md": NOTHING,
}

HUB_FOLDERS = ("docs/", "example/", "tool/ci/")
HUB_FILES = ("docs.json",)
QUIET_FOLDERS = ("tool/dev/",)
QUIET_FILES = ("install", "LICENSE", ".gitignore")


class Package:
    """A package of the repository: a folder with a tracked pubspec.yaml and CHANGELOG.md."""

    def __init__(self, folder: str, pubspec: str, published: bool):
        self.folder = folder
        self.published = published
        self.name = top_level_value(pubspec, "name") or folder
        self.version = top_level_value(pubspec, "version") or ""
        self.dependencies = section_keys(pubspec, "dependencies")
        self.dev_dependencies = section_keys(pubspec, "dev_dependencies")
        self.is_plugin = "analysis_server_plugin" in self.dependencies


class Repository:
    """The packages of a checkout, as packages.sh all lists them, and the pub workspaces they belong to."""

    def __init__(self, root: pathlib.Path):
        self.root = root
        tracked = git(root, "ls-files", "-z", "*pubspec.yaml", "pubspec.yaml").split("\0")
        changelogs = set(git(root, "ls-files", "-z", "*CHANGELOG.md").split("\0"))
        folders = sorted({os.path.dirname(path) for path in tracked if "/" in path})
        with_changelog = [folder for folder in folders if f"{folder}/CHANGELOG.md" in changelogs]
        published = [folder for folder in with_changelog if publish_to(root, folder) is None]
        unpublished = [
            folder
            for folder in with_changelog
            if publish_to(root, folder) == "none" and not any(folder.startswith(f"{other}/") for other in published)
        ]
        self.packages = {
            folder: Package(folder, read(root, f"{folder}/pubspec.yaml"), folder in published)
            for folder in sorted(published + unpublished)
        }
        self.workspaces = {}
        for folder in folders:
            pubspec = read(root, f"{folder}/pubspec.yaml")
            if folder not in self.packages and section_present(pubspec, "workspace"):
                self.workspaces[folder] = members(pubspec, folder)

    def owner(self, path: str) -> str | None:
        """The folder of the deepest package that holds [path]."""
        holders = [folder for folder in self.packages if path.startswith(f"{folder}/")]
        return max(holders, key=len) if holders else None

    def workspace_of(self, path: str) -> str | None:
        holders = [folder for folder in self.workspaces if path.startswith(f"{folder}/")]
        return max(holders, key=len) if holders else None


class Plan:
    """The packages a change reaches, why, and what each runs."""

    def __init__(self, repository: Repository):
        self.repository = repository
        self.full_reason = ""
        self.classes: dict[str, set[str]] = {}
        self.reasons: dict[str, str] = {}
        self.analyze_only: set[str] = set()
        self.dependents: set[str] = set()
        self.hub = False
        self.audit = False
        self.release_check_all = False

    @property
    def full(self) -> bool:
        return bool(self.full_reason)

    def everything(self, reason: str) -> None:
        if not self.full_reason:
            self.full_reason = reason

    def touch(self, folder: str, kind: str, path: str) -> None:
        had_api = API in self.classes.get(folder, set())
        self.classes.setdefault(folder, set()).add(kind)
        if folder not in self.reasons or (kind == API and not had_api):
            self.reasons[folder] = f"{path} changed ({kind})"

    def add_file(self, path: str) -> None:
        if path.endswith("pubspec.yaml"):
            self.audit = True
        folder = self.repository.owner(path)
        if folder is not None:
            self.touch(folder, kind_of(path[len(folder) + 1 :]), path)
            return
        workspace = self.repository.workspace_of(path)
        if workspace is not None:
            for member in self.repository.workspaces[workspace]:
                if member in self.repository.packages:
                    self.touch(member, API, path)
            return
        if path.startswith(".github/"):
            effect = GITHUB_FILES.get(path, EVERYTHING)
            if effect == EVERYTHING:
                self.everything(f"{path} changed, which the package jobs read")
            elif effect == RELEASE_CHECK:
                self.release_check_all = True
            return
        if path.startswith(HUB_FOLDERS) or path in HUB_FILES:
            self.hub = True
            return
        if path.startswith(QUIET_FOLDERS) or path in QUIET_FILES or ("/" not in path and path.endswith(".md")):
            return
        self.everything(f"{path} changed, which no rule of plan.py classes")

    def spread(self) -> None:
        """Adds the dependents of each package whose API changed."""
        packages = self.repository.packages
        queue = sorted(folder for folder, kinds in self.classes.items() if API in kinds)
        carried = set(queue)
        while queue:
            changed = packages[queue.pop(0)]
            for folder, package in packages.items():
                if folder == changed.folder or API in self.classes.get(folder, set()):
                    continue
                runtime = changed.name in package.dependencies
                dev = changed.name in package.dev_dependencies
                if not runtime and not dev:
                    continue
                reason = f"depends on {changed.name}"
                if changed.is_plugin and not package.is_plugin:
                    if folder not in self.dependents and folder not in self.analyze_only:
                        self.analyze_only.add(folder)
                        self.reasons.setdefault(folder, f"{reason}, an analyzer plugin")
                    continue
                self.analyze_only.discard(folder)
                if folder not in self.dependents:
                    self.dependents.add(folder)
                    if not self.classes.get(folder):
                        self.reasons[folder] = reason
                if runtime and folder not in carried:
                    carried.add(folder)
                    queue.append(folder)

    def all_packages(self) -> list[str]:
        return list(self.repository.packages)

    def folders(self, *kinds: str) -> list[str]:
        if self.full:
            return self.all_packages()
        return sorted(folder for folder, classes in self.classes.items() if classes & set(kinds))

    def tested(self) -> list[str]:
        if self.full:
            return self.all_packages()
        return sorted(set(self.folders(API, TESTS, EXAMPLE, DEVTOOLS)) | self.dependents)

    def analyzed(self) -> list[str]:
        if self.full:
            return self.all_packages()
        return sorted(set(self.tested()) | self.analyze_only)

    def released(self) -> list[str]:
        return [folder for folder in self.folders(API, EXAMPLE, DOCS) if self.repository.packages[folder].published]

    def release_checked(self) -> list[str]:
        if self.release_check_all:
            return self.all_packages()
        return self.folders(API, TESTS, EXAMPLE, DEVTOOLS, DOCS)

    def reason(self, folder: str) -> str:
        return self.full_reason if self.full else self.reasons.get(folder, "")


def release_order(repository: Repository) -> list[Package]:
    """The published packages, each after the packages of the repository it depends on."""
    published = {package.name: package for package in repository.packages.values() if package.published}
    ordered: list[Package] = []
    visiting: set[str] = set()

    def visit(package: Package) -> None:
        if package in ordered or package.name in visiting:
            return
        visiting.add(package.name)
        for name in sorted(package.dependencies):
            if name in published:
                visit(published[name])
        visiting.discard(package.name)
        ordered.append(package)

    for name in sorted(published):
        visit(published[name])
    return ordered


def needs(repository: Repository, folder: str) -> list[Package]:
    """The published packages of the repository that the package of [folder] lists in its dependencies."""
    published = {package.name: package for package in repository.packages.values() if package.published}
    package = repository.packages[folder]
    return [published[name] for name in sorted(package.dependencies) if name in published]


def kind_of(relative: str) -> str:
    """The class of a file of a package, from its [relative] path in that package."""
    first = relative.split("/", 1)[0]
    if "/" in relative:
        if first in TESTS_FOLDERS:
            return TESTS
        if first == "example":
            return EXAMPLE
        if first == "devtools":
            return DEVTOOLS
        if first in DOCS_FOLDERS:
            return DOCS
        return API
    if relative in TESTS_FILES:
        return TESTS
    if relative in DOCS_FILES or relative.endswith(".md"):
        return DOCS
    return API


def plan_of(repository: Repository, paths: list[str] | None) -> Plan:
    plan = Plan(repository)
    if paths is None:
        plan.everything("no previous commit to compare with")
        return plan
    for path in paths:
        plan.add_file(path)
    plan.spread()
    return plan


def changed_files(root: pathlib.Path, base: str, head: str) -> list[str] | None:
    if not base or set(base) == {"0"}:
        return None
    probe = subprocess.run(["git", "cat-file", "-e", f"{base}^{{commit}}"], cwd=root, capture_output=True)
    if probe.returncode != 0:
        return None
    output = git(root, "diff", "-z", "--name-only", "--no-renames", f"{base}...{head}")
    return [path for path in output.split("\0") if path]


def matrices(plan: Plan, is_push: bool) -> dict:
    root = plan.repository.root
    cache: dict[str, dict] = {}

    def described(folders: list[str]) -> list[dict]:
        for folder in folders:
            if folder not in cache:
                result = subprocess.run(
                    ["bash", str(HERE / "packages.sh"), "describe", folder],
                    cwd=root,
                    capture_output=True,
                    text=True,
                    check=True,
                )
                cache[folder] = json.loads(result.stdout)
        return [cache[folder] for folder in folders]

    tested = described(plan.tested())
    with_api = set(plan.folders(API))
    tests = []
    for package in tested:
        sdks = ["minimum", "stable"] if package["folder"] in with_api else ["stable"]
        if is_push:
            sdks.append("beta")
        shards = range(1, package["shards"] + 1)
        tests.extend(
            {"package": package, "sdk": sdk, "shard": shard, "shard_index": shard - 1} for sdk in sdks for shard in shards
        )
    full = described(plan.folders(API))
    return {
        "analyze": described(plan.analyzed()),
        "packages": tested,
        "tests": tests,
        "coverage": [
            {"package": package, "shard": shard, "shard_index": shard - 1}
            for package in tested
            for shard in range(1, package["shards"] + 1)
        ],
        "coverage_merge": [package for package in tested if package["shards"] > 1],
        "convergence": [package for package in tested if package["convergence"]],
        "devtools": [package for package in tested if package["devtools"]],
        "native": [package for package in full if package["native_crash"]],
        "platforms": [package for package in full if package["platform_tests"]],
        "engines": [
            {"package": package, "shard": shard, "shard_index": shard - 1}
            for package in tested
            if package["native_suite"]
            for shard in range(1, package["shards"] + 1)
        ],
        "downgrade": full,
        "published": described(plan.released()),
        "release_check": described(plan.release_checked()),
        "example": plan.full or plan.hub or is_push,
        "audit": plan.full or plan.audit or is_push,
    }


def rows(plan: Plan) -> list[list[str]]:
    """One row per package the change reaches: name, analyze, test, pub.dev checks, why."""
    packages = plan.repository.packages
    analyzed, tested = set(plan.analyzed()), set(plan.tested())
    with_api, released = set(plan.folders(API)), set(plan.released())
    found = []
    for folder in sorted(analyzed | released | set(plan.release_checked())):
        test = "minimum, stable" if folder in with_api else ("stable" if folder in tested else "")
        found.append(
            [
                packages[folder].name,
                "yes" if folder in analyzed else "",
                test,
                "yes" if folder in released else "",
                plan.reason(folder),
            ]
        )
    return found


def text(plan: Plan) -> str:
    lines = [f"Every package: {plan.full_reason}."] if plan.full else []
    found = rows(plan)
    if found:
        lines.append(f"{'package':32} {'analyze':8} {'test':16} {'pub.dev':8} why")
        lines += [f"{name:32} {analyze:8} {test:16} {pub:8} {why}" for name, analyze, test, pub, why in found]
    else:
        lines.append("No package job: only the checks of the whole repository run.")
    lines.append(f"Example and docs snippets: {'yes' if plan.full or plan.hub else 'no'}")
    return "\n".join(lines)


def summary(plan: Plan) -> str:
    lines = ["### Packages to check", ""]
    if plan.full:
        lines += [f"Every package: {plan.full_reason}.", ""]
    found = rows(plan)
    if not found:
        lines.append("No package job: only the checks of the whole repository run.")
    else:
        lines += ["| Package | Analyze | Test | pub.dev checks | Why |", "|---|---|---|---|---|"]
        lines += [f"| {' | '.join(row)} |" for row in found]
    return "\n".join(lines) + "\n"


def git(root: pathlib.Path, *arguments: str) -> str:
    return subprocess.run(["git", *arguments], cwd=root, capture_output=True, text=True, check=True).stdout


def read(root: pathlib.Path, path: str) -> str:
    return (root / path).read_text(encoding="utf-8")


def publish_to(root: pathlib.Path, folder: str) -> str | None:
    value = top_level_value(read(root, f"{folder}/pubspec.yaml"), "publish_to")
    return value.strip("'\"") if value is not None else None


def top_level_value(pubspec: str, key: str) -> str | None:
    for line in pubspec.splitlines():
        if line.startswith(f"{key}:"):
            return line.split(":", 1)[1].split("#", 1)[0].strip()
    return None


def section_present(pubspec: str, key: str) -> bool:
    return any(line.startswith(f"{key}:") for line in pubspec.splitlines())


def section_keys(pubspec: str, key: str) -> list[str]:
    keys, inside = [], False
    for line in pubspec.splitlines():
        if line.startswith(f"{key}:"):
            inside = True
            continue
        if line and not line[0].isspace():
            inside = False
        if inside and line.startswith("  ") and not line.startswith("   ") and ":" in line:
            keys.append(line.strip().split(":", 1)[0])
    return keys


def members(pubspec: str, folder: str) -> list[str]:
    found, inside = [], False
    for line in pubspec.splitlines():
        if line.startswith("workspace:"):
            inside = True
            continue
        if line and not line[0].isspace() and not line.startswith("-"):
            inside = False
        if inside and line.strip().startswith("- "):
            found.append(f"{folder}/{line.strip()[2:].strip()}")
    return found


def main(arguments: list[str]) -> int:
    parser = argparse.ArgumentParser(description="Plans the package jobs of ci.yml from the impact of a change.")
    parser.add_argument("--base", default="")
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--files", nargs="*")
    parser.add_argument("--full", action="store_true")
    parser.add_argument("--push", action="store_true", help="a run of main, which also tests on Flutter beta")
    parser.add_argument("--format", choices=["json", "text", "summary"], default="text")
    parser.add_argument(
        "--release-order",
        action="store_true",
        help="print the published packages, dependencies first: folder, name and their dependencies of the repository",
    )
    parser.add_argument("--needs", metavar="FOLDER", help="print the name and version of each package FOLDER needs")
    options = parser.parse_args(arguments)

    root = pathlib.Path(git(HERE, "rev-parse", "--show-toplevel").strip())
    if options.release_order:
        repository = Repository(root)
        for package in release_order(repository):
            names = ",".join(dependency.name for dependency in needs(repository, package.folder))
            print(f"{package.folder}\t{package.name}\t{names}")
        return 0
    if options.needs:
        for package in needs(Repository(root), options.needs):
            print(f"{package.name} {package.version}")
        return 0
    if options.full:
        paths = None
    elif options.files is not None:
        paths = options.files
    else:
        paths = changed_files(root, options.base, options.head)
    plan = plan_of(Repository(root), paths)
    if options.format == "json":
        print(json.dumps(matrices(plan, options.push), separators=(",", ":")))
    elif options.format == "summary":
        print(summary(plan), end="")
    else:
        print(text(plan))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
