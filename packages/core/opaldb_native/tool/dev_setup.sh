#!/usr/bin/env bash
set -euo pipefail

root="${1:-$(pwd)}"
mkdir -p "$root"
cd "$root"

for repository in fiber_opaldb_dart engine fiber_opaldb; do
  if [[ -d "$repository/.git" ]]; then
    echo "$repository is there already: git -C $repository pull"
  else
    git clone "https://github.com/d-fiber/$repository.git"
  fi
done

cat > fiber_opaldb/pubspec_overrides.yaml <<'YAML'
dependency_overrides:
  fiber_opaldb_dart:
    path: ../fiber_opaldb_dart
YAML

(cd fiber_opaldb_dart && dart pub get)
(cd fiber_opaldb && dart pub get)

cat <<'TEXT'
The three repositories lie side by side, and fiber_opaldb reads fiber_opaldb_dart from ../fiber_opaldb_dart.

  cd fiber_opaldb_dart && dart test                         the API, on the engine written in Dart
  cd fiber_opaldb && dart test                              the hook and the delivered libraries
  cd fiber_opaldb && dart run tool/sdk_suite.dart           every test of the API on the native engine
  cd engine && cargo test --workspace            the engine

To try a change of the engine before a delivery, add to fiber_opaldb/pubspec.yaml, without committing it:

  hooks:
    user_defines:
      fiber_opaldb:
        source_build: true
        core_path: ../engine
TEXT
