#!/usr/bin/env bash
set -euo pipefail

root="${1:-$(pwd)}"
mkdir -p "$root"
cd "$root"

for entry in fiber_opaldb_dart:dart engine:core fiber_opaldb:native; do
  repository="${entry%%:*}"
  folder="${entry#*:}"
  if [[ -d "$folder/.git" ]]; then
    echo "$repository is there already: git -C $folder pull"
  else
    git clone "https://github.com/d-fiber/$repository.git" "$folder"
  fi
done

cat > native/pubspec_overrides.yaml <<'YAML'
dependency_overrides:
  fiber_opaldb_dart:
    path: ../dart
YAML

(cd dart && dart pub get)
(cd native && dart pub get)

cat <<'TEXT'
The three repositories lie side by side: fiber_opaldb in native, fiber_opaldb_dart in dart and the engine repository in core, and fiber_opaldb reads fiber_opaldb_dart from ../dart.

  cd dart && dart test                              the API, on the engine written in Dart
  cd native && dart test                            the hook and the delivered libraries
  cd native && dart run tool/sdk_suite.dart         every test of the API on the native engine
  cd core && cargo test --workspace                 the engine

To try a change of the engine before a delivery, add to native/pubspec.yaml, without committing it:

  hooks:
    user_defines:
      fiber_opaldb:
        source_build: true
        core_path: ../core
TEXT
