#!/usr/bin/env bash
set -euo pipefail

# The published packages of the repository, and what the workflows need to know about them.
#
#   packages.sh list                 the folder of each package, one per line
#   packages.sh matrix <base> <head> the packages a change touches, and the packages that depend on them, as JSON
#   packages.sh link <folder>        writes the pubspec_overrides.yaml that makes a package use the folders of the
#                                    packages of the repository it depends on
#   packages.sh tag <tag>            the folder and the version of the package of a tag <package>-v<version>
#
# A package is a folder with a tracked pubspec.yaml and CHANGELOG.md whose pubspec has no publish_to. Every package is
# checked when a change touches the files the workflows share, or when there is no previous commit to compare with.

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

describe() {
  local folder="$1"
  jq -n -c \
    --arg folder "$folder" \
    --arg name "$(field "$folder" name)" \
    --arg sdk "$(minimum_sdk "$folder")" \
    --argjson example "$([[ -f "$folder/example/pubspec.yaml" ]] && echo true || echo false)" \
    --argjson run_example "$([[ -f "$folder/example/bin/main.dart" ]] && echo true || echo false)" \
    --argjson convergence "$([[ -d "$folder/test/convergence" ]] && echo true || echo false)" \
    '{folder: $folder, name: $name, minimum_sdk: $sdk, example: $example, run_example: $run_example, convergence: $convergence}'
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
  local folder="$1" lines=()
  for dependency in $(dependencies_of "$folder"); do
    while read -r other; do
      if [[ "$other" != "$folder" && "$(field "$other" name)" == "$dependency" ]]; then
        lines+=("  $dependency:" "    path: $(python3 -c 'import os, sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$other" "$folder")")
      fi
    done < <(list)
  done
  if [[ "${#lines[@]}" -eq 0 ]]; then
    echo "$folder depends on no package of the repository."
    return
  fi
  printf '%s\n' "dependency_overrides:" "${lines[@]}" > "$folder/pubspec_overrides.yaml"
  echo "$folder/pubspec_overrides.yaml:"
  cat "$folder/pubspec_overrides.yaml"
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
  *)
    echo "Usage: packages.sh list | matrix <base> <head> | link <folder> | tag <tag>" >&2
    exit 64
    ;;
esac
