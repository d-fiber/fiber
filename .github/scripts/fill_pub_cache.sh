#!/usr/bin/env bash
set -euo pipefail

# Usage: fill_pub_cache.sh
#
# Fetches into the pub cache the dependencies of every package of the repository, of its nested projects and of its
# examples, twice: once from pub.dev alone, which brings the published versions of the packages of this repository that
# the tests resolve with `pub get --offline` in the apps they create, then with the pubspec_overrides.yaml of
# packages.sh link, as the jobs resolve them. A pub get that fails, such as one asking for a version pub.dev does not
# have yet, is only a warning. The key of the cache hashes this script, so a change here fills a new cache.

cd "$(git rev-parse --show-toplevel)"
here=.github/scripts

fetch() {
  local folder="$1" tool="$2" project
  for project in . $(bash "$here/packages.sh" describe "$folder" | jq -r '[.projects[], .examples[]] | unique | .[]'); do
    (cd "$folder/$project" && "$tool" pub get < /dev/null > /dev/null 2>&1) || echo "::warning::pub get failed in $folder/$project ($3)"
  done
}

for folder in $(bash "$here/packages.sh" list); do
  tool="$(bash "$here/packages.sh" describe "$folder" | jq -r .tool)"
  find "$folder" -name pubspec_overrides.yaml -not -path '*/.dart_tool/*' -delete
  fetch "$folder" "$tool" "pub.dev"
  bash "$here/packages.sh" link "$folder" > /dev/null
  fetch "$folder" "$tool" "repository"
done
