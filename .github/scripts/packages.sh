#!/usr/bin/env bash
set -euo pipefail

# The published packages of the repository, and what the workflows need to know about them.
#
#   packages.sh list                 the folder of each package, one per line
#   packages.sh matrix <base> <head> the packages a change touches, and the packages that depend on them, as JSON
#   packages.sh link <folder>        writes the pubspec_overrides.yaml that makes a package use the folders of the
#                                    packages of the repository it depends on
#   packages.sh tag <tag>            the folder and the version of the package of a tag <package>-v<version>
#   packages.sh dependabot           the folder each package is updated from by dependabot, one per line
#   packages.sh projects             the projects nested in the packages, such as their examples, one per line
#
# A package is a folder with a tracked pubspec.yaml and CHANGELOG.md whose pubspec has no publish_to. Every package is
# checked when a change touches the files the workflows share, or when there is no previous commit to compare with.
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

list() {
  git ls-files '*pubspec.yaml' 'pubspec.yaml' | while read -r pubspec; do
    folder="$(dirname "$pubspec")"
    if [[ -n "$(git ls-files "$folder/CHANGELOG.md")" ]] && ! grep -q '^publish_to:' "$pubspec"; then
      echo "$folder"
    fi
  done | sort
}

dependencies_of() {
  awk '
    /^(dependencies|dev_dependencies):/ { inside = 1; next }
    /^[^[:space:]]/ { inside = 0 }
    inside && /^  [a-z0-9_]+:/ { sub(/^  /, ""); sub(/:.*/, ""); print }
  ' "$1/pubspec.yaml"
}

minimum_sdk() {
  sed -n 's/^[[:space:]]*sdk:[[:space:]]*["'\'']*>=\([0-9][0-9.]*\).*/\1/p' "$1/pubspec.yaml" | head -n 1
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
  packages="$(list)"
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
    --argjson styles "$([[ -f "$folder/tool/generate_styles.dart" ]] && echo true || echo false)" \
    --argjson projects "$projects" \
    '{folder: $folder, name: $name, tool: (if $flutter then "flutter" else "dart" end), flutter: $flutter,
      minimum_sdk: $sdk, minimum_flutter: $minimum_flutter, example: $example, run_example: $run_example,
      convergence: $convergence, devtools: $devtools, chrome: $chrome, styles: $styles, projects: $projects,
      analyze: (["."] + [$projects[] | select(startswith("."))] | join(" "))}'
}

matrix() {
  local base="$1" head="$2"
  local packages=() selected=()
  while read -r folder; do packages+=("$folder"); done < <(list)

  local changed=()
  if [[ -z "$base" || "$base" =~ ^0+$ ]] || ! git cat-file -e "$base^{commit}" 2>/dev/null; then
    selected=("${packages[@]}")
  else
    while IFS= read -r -d '' path; do changed+=("$path"); done < <(git diff -z --name-only "$base...$head")
    for path in "${changed[@]}"; do
      if [[ "$path" == .github/workflows/* || "$path" == .github/scripts/* ]]; then
        selected=("${packages[@]}")
        break
      fi
      for folder in "${packages[@]}"; do
        if [[ "$path" == "$folder/"* ]] && [[ ! " ${selected[*]-} " == *" $folder "* ]]; then
          selected+=("$folder")
        fi
      done
    done
    local grew=1
    while [[ "$grew" -eq 1 ]]; do
      grew=0
      for folder in "${packages[@]}"; do
        [[ " ${selected[*]-} " == *" $folder "* ]] && continue
        for dependency in $(dependencies_of "$folder"); do
          for picked in "${selected[@]-}"; do
            if [[ -n "$picked" && "$(field "$picked" name)" == "$dependency" ]]; then
              selected+=("$folder")
              grew=1
              continue 3
            fi
          done
        done
      done
    done
  fi

  {
    for folder in "${selected[@]-}"; do
      if [[ -n "$folder" ]]; then
        describe "$folder"
      fi
    done
  } | jq -s -c 'sort_by(.folder)'
}

link() {
  local root lines=() members=() names=() dependencies=()
  root="$(workspace_root "$1")"
  while read -r member; do members+=("$member"); names+=("$(field "$member" name)"); done < <(workspace_members_or_self "$root")
  for member in "${members[@]}"; do
    for dependency in $(dependencies_of "$member"); do dependencies+=("$dependency"); done
  done
  for dependency in $(printf '%s\n' "${dependencies[@]-}" | sort -u); do
    [[ -z "$dependency" || " ${names[*]} " == *" $dependency "* ]] && continue
    while read -r other; do
      if [[ "$(field "$other" name)" == "$dependency" ]]; then
        lines+=("  $dependency:" "    path: $(python3 -c 'import os, sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$other" "$root")")
      fi
    done < <(list)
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
  list | while read -r folder; do
    nested_projects "$folder" | while read -r project; do
      echo "$folder/$project"
    done
  done
}

dependabot() {
  list | while read -r folder; do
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
  matrix) matrix "${2:-}" "${3:-HEAD}" ;;
  link) link "$2" ;;
  tag) tag "$2" ;;
  dependabot) dependabot ;;
  projects) projects ;;
  *)
    echo "Usage: packages.sh list | matrix <base> <head> | link <folder> | tag <tag> | dependabot | projects" >&2
    exit 64
    ;;
esac
