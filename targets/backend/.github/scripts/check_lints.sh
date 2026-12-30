#!/usr/bin/env bash
set -euo pipefail

# tool/lints/backend_project is a backend as a project writes one: routes in lib/, and in lib/src/
# the helpers they share, a constant, a class and a function, with no service. It must analyze
# with no issue under package:fiber_backend/lints.yaml, which holds the general rules and none of
# the rules of the layout of a services package.

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$ROOT/tool/lints/backend_project"

dart pub get
dart analyze --fatal-infos lib
