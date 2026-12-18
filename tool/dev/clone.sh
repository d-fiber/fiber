#!/usr/bin/env bash
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
parent="$(dirname "$here")"
organization="${FIBER_ORGANIZATION:-https://github.com/d-fiber}"
repositories=(
  fiber_app_lints:lints/app
  fiber_services_lints:lints/services
  fiber_app:app
  fiber_services:services
  fiber_app_spec:spec
  fiber_forge:forge
  fiber_cli:cli
)

for entry in "${repositories[@]}"; do
  name="${entry%%:*}"
  folder="${entry#*:}"
  if [ -d "$parent/$folder/.git" ]; then
    echo "$name is already cloned in $parent/$folder"
  else
    mkdir -p "$(dirname "$parent/$folder")"
    git clone "$organization/$name.git" "$parent/$folder"
  fi
done

overrides() {
  local folder="$1"
  shift
  {
    echo "dependency_overrides:"
    while [ "$#" -gt 0 ]; do
      echo "  $1:"
      echo "    path: $2"
      shift 2
    done
  } >"$folder/pubspec_overrides.yaml"
  echo "wrote ${folder#"$parent"/}/pubspec_overrides.yaml"
}

overrides "$parent/app" fiber_app_lints ../lints/app
overrides "$parent/services" fiber_services_lints ../lints/services
overrides "$parent/forge/web" fiber_app ../../app
overrides "$parent/cli" fiber_forge_sdk ../forge/sdk fiber_forge_server ../forge/sdk/server
for app in app desktop web; do
  overrides "$here/example/$app" fiber_app ../../../app
done
overrides "$here/example/services" fiber_services ../../../services

echo "Every repository of Fiber is in $parent. Remove a pubspec_overrides.yaml to go back to the released package."
