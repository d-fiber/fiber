#!/usr/bin/env bash
set -euo pipefail

# The published packages of the repository, and what the workflows need to know about them.
#
#   packages.sh list                 the folder of each published package, one per line
#   packages.sh all                  the folder of each package, published or not, one per line
#   packages.sh link <folder>        writes the pubspec_overrides.yaml that makes a package, and each project nested in
#                                    it, use the folders of the packages of the repository it depends on, directly or not
#   packages.sh tag <tag>            the folder and the version of the package of a tag <package>-v<version>
#   packages.sh dependabot           the folder each package is updated from by dependabot, one per line
#   packages.sh projects             the projects nested in the packages, such as their examples, one per line
#   packages.sh describe <folder>    what the workflows need to know about one package, as JSON, for plan.py
#
# A package is a folder with a tracked pubspec.yaml and CHANGELOG.md. It is published to pub.dev when its pubspec has no
# publish_to. With `publish_to: none`, it is released as a git tag <package>-v<version> that projects take by git, and it
# is checked like the others but neither scored, documented nor published; a folder inside another package, such as a
# DevTools app, is not one. plan.py picks the packages a change reaches.
#
# The workflows also read, in the folder of a package: example/ and example/<name>/, the examples analyzed and tested
# with it; tool/dev/compose.yaml and tool/dev/compose.env, the services its tests reach and their addresses;
# native/prebuilt/<target>/manifest.json, a compiled library that must match its manifest; and
# example/integration_test/native_crash_app.dart, the app the native crash jobs build and crash.
#
# A project nested in a package is a folder below it with a tracked pubspec.yaml that is no package itself, outside
# `test/` and `.fixtures/`: an example, a DevTools app, a corpus. The workflows fetch it before the analysis and the
# tests of the package, and the analysis covers the nested projects of a hidden folder, which `dart analyze .` skips.
#
# A package with `resolution: workspace` belongs to the pub workspace of the closest folder above it whose pubspec lists
# `workspace:`. Its dependencies resolve, and are overridden and updated, at the root of that workspace.

root="$(git rev-parse --show-toplevel)"
cd "$root"

field() {
  sed -n "s/^$2:[[:space:]]*\([^[:space:]]*\).*/\1/p" "$1/pubspec.yaml" | head -n 1
}

# The packages analyzed by analyze.sh, one `dart analyze` per folder and per nested package, as their former
# repositories analyzed them. The others run one `dart analyze` over their folder, then over example/.
folder_analysis=(packages/backend_engine services/app services/backend services/core targets/backend)

# The packages whose generated files carry the Fiber header too, which check_headers.sh checks.
strict_headers=(packages/backend_engine services/backend services/core targets/backend)

# The packages whose build hook and native engine are tested on Linux x64 and arm64, macOS and Windows, with the test
# folders that do it, as their former repositories tested them.
platform_tests=("packages/core/opaldb=test/src/hook test/src/tool test/src/engine")

# The packages whose whole suite runs again on their native engine, `dart test -P native` with this variable, on Linux
# and macOS.
native_suites=(packages/core/opaldb=OPALDB_ENGINE)

# The packages whose tests take longer than the 30 minutes of ci.yml, and their timeout in minutes.
test_timeouts=(packages/core/opaldb=75)

# The packages whose tests, coverage and native engine suite run split into this many jobs, each a shard of the tests
# of every file, as `dart test --total-shards` splits them, so that no job takes much longer than the others. The
# others have one.
shards=(targets/app=4 packages/core/opaldb=3)

# The coverage minimum of a package below the 95 % of ci.yml, measured without its generated files (`gen/` folders and
# `.g.dart` files), as its former repository measured it. The 64 % of packages/backend_engine is provisional: it started
# at what its own tests reached when the engine moved out of services/backend, and it rises as tests are added, up to
# the default (https://github.com/d-fiber/fiber/issues/179). Its 90 % is measured in the job of services/backend.
coverage_minimums=(services/backend=90 targets/backend=90 packages/backend_engine=64)

# The package whose coverage job also measures another, with the tests of both, at its own minimum: the tests of
# services/backend run most of packages/backend_engine through its public libraries.
coverage_covers=(services/backend=packages/backend_engine)

coverage_cover() {
  local entry
  for entry in "${coverage_covers[@]}"; do
    if [[ "${entry%=*}" == "$1" ]]; then
      echo "${entry#*=}"
      return
    fi
  done
}

entry_of() {
  local folder="$1" entry
  shift
  for entry in "$@"; do
    if [[ "${entry%%=*}" == "$folder" ]]; then
      echo "${entry#*=}"
      return
    fi
  done
}

coverage_minimum() {
  local entry
  for entry in "${coverage_minimums[@]}"; do
    if [[ "${entry%=*}" == "$1" ]]; then
      echo "${entry#*=}"
      return
    fi
  done
}

with_changelog() {
  git ls-files '*pubspec.yaml' 'pubspec.yaml' | while read -r pubspec; do
    folder="$(dirname "$pubspec")"
    if [[ -n "$(git ls-files "$folder/CHANGELOG.md")" ]]; then
      echo "$folder"
    fi
  done | sort
}

list() {
  with_changelog | while read -r folder; do
    grep -q '^publish_to:' "$folder/pubspec.yaml" || echo "$folder"
  done
}

unpublished() {
  local published=()
  while read -r folder; do published+=("$folder"); done < <(list)
  with_changelog | while read -r folder; do
    grep -q '^publish_to:[[:space:]]*none' "$folder/pubspec.yaml" || continue
    local inside=false
    for other in "${published[@]-}"; do
      [[ -n "$other" && "$folder" == "$other/"* ]] && inside=true
    done
    [[ "$inside" == false ]] && echo "$folder"
  done
}

all() {
  { list; unpublished; } | sort
}

examples() {
  git ls-files -- "$1/example/pubspec.yaml" "$1/example/*/pubspec.yaml" | while read -r pubspec; do
    folder="$(dirname "$pubspec")"
    echo "${folder#"$1"/}"
  done | sort
}

# The folders of the path dependencies of the package in $1, relative to the root of the repository.
path_dependencies_of() {
  awk '
    /^(dependencies|dev_dependencies):/ { inside = 1; next }
    /^[^[:space:]]/ { inside = 0 }
    inside && /^    path:/ { sub(/^    path:[[:space:]]*/, ""); print }
  ' "$1/pubspec.yaml" | while read -r relative; do
    python3 -c 'import os, sys; print(os.path.relpath(os.path.normpath(os.path.join(sys.argv[1], sys.argv[2]))))' "$1" "$relative"
  done
}

# The package in $1 and, recursively, the folders of its path dependencies that are no package of the repository, such
# as the services package of a hub example: their own dependencies resolve in the pub get of $1.
self_and_local_paths() {
  local queue=("$1") seen=() folder dependency
  while [[ "${#queue[@]}" -gt 0 ]]; do
    folder="${queue[0]}"
    queue=("${queue[@]:1}")
    [[ " ${seen[*]-} " == *" $folder "* ]] && continue
    seen+=("$folder")
    echo "$folder"
    for dependency in $(path_dependencies_of "$folder"); do
      if [[ -f "$dependency/pubspec.yaml" && " $(all | tr '\n' ' ') " != *" $dependency "* ]]; then
        queue+=("$dependency")
      fi
    done
  done
}

dependencies_of() {
  awk '
    /^(dependencies|dev_dependencies):/ { inside = 1; next }
    /^[^[:space:]]/ { inside = 0 }
    inside && /^  [a-z0-9_]+:/ { sub(/^  /, ""); sub(/:.*/, ""); print }
  ' "$1/pubspec.yaml"
}

minimum_sdk() {
  sed -E -n 's/^[[:space:]]*sdk:[[:space:]]*["'\'']*(>=|\^)([0-9][0-9.]*).*/\2/p' "$1/pubspec.yaml" | head -n 1
}

minimum_flutter() {
  sed -n '/^environment:/,/^[^[:space:]]/s/^[[:space:]]*flutter:[[:space:]]*["'\'']*>=\([0-9][0-9.]*\).*/\1/p' "$1/pubspec.yaml" | head -n 1
}

uses_flutter() {
  grep -q '^[[:space:]]*sdk:[[:space:]]*flutter[[:space:]]*$' "$1/pubspec.yaml"
}

workspace_root() {
  local folder="$1"
  if ! grep -q '^resolution:[[:space:]]*workspace' "$folder/pubspec.yaml"; then
    echo "$folder"
    return
  fi
  local parent="$folder"
  while [[ "$parent" != "." ]]; do
    parent="$(dirname "$parent")"
    if [[ -f "$parent/pubspec.yaml" ]] && grep -q '^workspace:' "$parent/pubspec.yaml"; then
      echo "$parent"
      return
    fi
  done
  echo "$folder has resolution: workspace but no workspace above it." >&2
  exit 1
}

workspace_members() {
  local root="$1"
  echo "$root"
  sed -n '/^workspace:/,/^[^[:space:]-]/s/^[[:space:]]*-[[:space:]]*\([^[:space:]]*\).*/\1/p' "$root/pubspec.yaml" | while read -r member; do
    echo "$root/$member"
  done
}

nested_projects() {
  local folder="$1" packages
  packages="$(all)"
  git ls-files "$folder/*pubspec.yaml" | while read -r pubspec; do
    local project relative
    project="$(dirname "$pubspec")"
    relative="${project#"$folder"/}"
    [[ "$project" == "$folder" ]] && continue
    grep -qx "$project" <<< "$packages" && continue
    [[ "/$relative/" == */test/* || "/$relative/" == */.fixtures/* ]] && continue
    echo "$relative"
  done | sort
}

describe() {
  local folder="$1" flutter=false projects
  if uses_flutter "$folder"; then flutter=true; fi
  projects="$(nested_projects "$folder" | jq -R . | jq -s -c .)"
  jq -n -c \
    --arg folder "$folder" \
    --arg name "$(field "$folder" name)" \
    --arg sdk "$(minimum_sdk "$folder")" \
    --arg minimum_flutter "$(minimum_flutter "$folder")" \
    --argjson flutter "$flutter" \
    --argjson devtools "$([[ -f "$folder/devtools/pubspec.yaml" ]] && echo true || echo false)" \
    --argjson chrome "$([[ "$flutter" == true ]] && grep -q '^  chrome:' "$folder/dart_test.yaml" 2>/dev/null && echo true || echo false)" \
    --argjson example "$([[ -f "$folder/example/pubspec.yaml" ]] && echo true || echo false)" \
    --argjson run_example "$([[ -f "$folder/example/bin/main.dart" ]] && echo true || echo false)" \
    --argjson convergence "$([[ -d "$folder/test/convergence" ]] && echo true || echo false)" \
    --argjson published "$(grep -q '^publish_to:' "$folder/pubspec.yaml" && echo false || echo true)" \
    --argjson examples "$(examples "$folder" | jq -R . | jq -s -c .)" \
    --argjson compose "$([[ -f "$folder/tool/dev/compose.yaml" ]] && echo true || echo false)" \
    --argjson prebuilt "$([[ -d "$folder/native/prebuilt" ]] && echo true || echo false)" \
    --argjson folder_analysis "$([[ " ${folder_analysis[*]} " == *" $folder "* ]] && echo true || echo false)" \
    --argjson strict_headers "$([[ " ${strict_headers[*]} " == *" $folder "* ]] && echo true || echo false)" \
    --arg minimum_coverage "$(coverage_minimum "$folder")" \
    --arg covers "$(coverage_cover "$folder")" \
    --arg covers_name "$(cover="$(coverage_cover "$folder")"; [[ -n "$cover" ]] && field "$cover" name)" \
    --arg platform_tests "$(entry_of "$folder" "${platform_tests[@]}")" \
    --arg native_suite "$(entry_of "$folder" "${native_suites[@]}")" \
    --arg timeout "$(entry_of "$folder" "${test_timeouts[@]}")" \
    --argjson shards "$(shard_count=$(entry_of "$folder" "${shards[@]}"); echo "${shard_count:-1}")" \
    --argjson native_crash "$([[ -f "$folder/example/integration_test/native_crash_app.dart" ]] && echo true || echo false)" \
    --argjson styles "$([[ -f "$folder/tool/generate_styles.dart" ]] && echo true || echo false)" \
    --argjson projects "$projects" \
    '{folder: $folder, name: $name, tool: (if $flutter then "flutter" else "dart" end), flutter: $flutter,
      minimum_sdk: $sdk, minimum_flutter: $minimum_flutter, example: $example, examples: $examples,
      run_example: $run_example, convergence: $convergence, devtools: $devtools, chrome: $chrome,
      published: $published, compose: $compose, prebuilt: $prebuilt, folder_analysis: $folder_analysis, strict_headers: $strict_headers, minimum_coverage: $minimum_coverage,
      covers: $covers, covers_name: $covers_name,
      native_crash: $native_crash, styles: $styles, projects: $projects,
      analyze: (["."] + [$projects[] | select(startswith("."))] | join(" ")),
      platform_tests: $platform_tests, native_suite: $native_suite, shards: $shards,
      timeout: (if $timeout == "" then 30 else ($timeout | tonumber) end)}'
}


link() {
  link_folder "$1"
  local project
  for project in $({ examples "$1"; nested_projects "$1"; } | sort -u); do
    if [[ "$(workspace_root "$1/$project")" == "$1/$project" ]]; then
      link_folder "$1/$project"
    fi
  done
}

link_folder() {
  local root lines=() members=() names=() dependencies=() packages=() package_names=()
  root="$(workspace_root "$1")"
  while read -r member; do members+=("$member"); names+=("$(field "$member" name)"); done < <(workspace_members_or_self "$root")
  while read -r other; do packages+=("$other"); package_names+=("$(field "$other" name)"); done < <(all)
  for member in "${members[@]}"; do
    for local_folder in $(self_and_local_paths "$member"); do
      for dependency in $(dependencies_of "$local_folder"); do dependencies+=("$dependency"); done
    done
  done
  local grew=1 index
  while [[ "$grew" -eq 1 ]]; do
    grew=0
    for index in "${!packages[@]}"; do
      [[ " ${dependencies[*]-} " == *" ${package_names[$index]} "* ]] || continue
      for dependency in $(dependencies_of "${packages[$index]}"); do
        [[ " ${package_names[*]} " == *" $dependency "* ]] || continue
        if [[ ! " ${dependencies[*]} " == *" $dependency "* ]]; then
          dependencies+=("$dependency")
          grew=1
        fi
      done
    done
  done
  for dependency in $(printf '%s\n' "${dependencies[@]-}" | sort -u); do
    [[ -z "$dependency" || " ${names[*]} " == *" $dependency "* ]] && continue
    for index in "${!packages[@]}"; do
      if [[ "${package_names[$index]}" == "$dependency" ]]; then
        lines+=("  $dependency:" "    path: $(python3 -c 'import os, sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "${packages[$index]}" "$root")")
      fi
    done
  done
  if [[ "${#lines[@]}" -eq 0 ]]; then
    echo "$root depends on no package of the repository."
    return
  fi
  printf '%s\n' "dependency_overrides:" "${lines[@]}" > "$root/pubspec_overrides.yaml"
  echo "$root/pubspec_overrides.yaml:"
  cat "$root/pubspec_overrides.yaml"
}

workspace_members_or_self() {
  if grep -q '^workspace:' "$1/pubspec.yaml"; then
    workspace_members "$1"
  else
    echo "$1"
  fi
}

projects() {
  all | while read -r folder; do
    nested_projects "$folder" | while read -r project; do
      echo "$folder/$project"
    done
  done
}

dependabot() {
  all | while read -r folder; do
    workspace_root "$folder"
  done | sort -u
}

tag() {
  local tag="$1"
  local name="${tag%-v*}" version="${tag##*-v}"
  if [[ "$name" == "$tag" || -z "$version" ]]; then
    echo "$tag is not a tag <package>-v<version>." >&2
    exit 1
  fi
  while read -r folder; do
    if [[ "$(field "$folder" name)" == "$name" ]]; then
      if [[ "$(field "$folder" version)" != "$version" ]]; then
        echo "$folder/pubspec.yaml is at $(field "$folder" version), not at $version." >&2
        exit 1
      fi
      echo "directory=$folder"
      echo "name=$name"
      echo "version=$version"
      if uses_flutter "$folder"; then echo "tool=flutter"; else echo "tool=dart"; fi
      return
    fi
  done < <(list)
  echo "No package of the repository is named $name." >&2
  exit 1
}

command="${1:-}"
case "$command" in
  list) list ;;
  all) all ;;
  link) link "$2" ;;
  tag) tag "$2" ;;
  dependabot) dependabot ;;
  projects) projects ;;
  describe) describe "$2" ;;
  *)
    echo "Usage: packages.sh list | all | link <folder> | tag <tag> | dependabot | projects | describe <folder>" >&2
    exit 64
    ;;
esac
