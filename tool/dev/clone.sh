#!/usr/bin/env bash
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
parent="$(dirname "$here")"
organization="${FIBER_ORGANIZATION:-https://github.com/d-fiber}"
repositories=(fiber_app_lints fiber_services_lints fiber_app fiber_services fiber_forge fiber_cli)

for name in "${repositories[@]}"; do
  if [ -d "$parent/$name/.git" ]; then
    echo "$name is already cloned in $parent/$name"
  else
    git clone "$organization/$name.git" "$parent/$name"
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

overrides "$parent/fiber_app" fiber_app_lints ../fiber_app_lints
overrides "$parent/fiber_services" fiber_services_lints ../fiber_services_lints
overrides "$parent/fiber_forge/web" fiber_app ../../fiber_app
overrides "$parent/fiber_cli" fiber_forge_sdk ../fiber_forge/sdk fiber_forge_server ../fiber_forge/sdk/server
for app in app desktop web; do
  overrides "$here/example/$app" fiber_app ../../../fiber_app
done
overrides "$here/example/services" fiber_services ../../../fiber_services

echo "Every repository of Fiber is in $parent. Remove a pubspec_overrides.yaml to go back to the released package."
