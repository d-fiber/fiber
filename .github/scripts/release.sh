#!/usr/bin/env bash
set -euo pipefail

# Tags and publishes each package whose version a push to main changed.
#
#   release.sh <before>
#
# For each package whose version differs from the one of <before>, with its section at the top of its CHANGELOG.md,
# and which pub.dev does not have yet, it pushes the tag <package>-v<version>, then starts publish.yml on that tag.
# A tag pushed with the token of a workflow starts no workflow, hence the explicit start.

before="$1"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$(git rev-parse --show-toplevel)"

released=0
while read -r folder; do
  outputs="$(mktemp)"
  GITHUB_OUTPUT="$outputs" bash "$here/check_release.sh" "$folder" "$before"
  changed="$(sed -n 's/^changed=//p' "$outputs")"
  version="$(sed -n 's/^version=//p' "$outputs")"
  rm -f "$outputs"
  [[ "$changed" == "true" ]] || continue

  name="$(sed -n 's/^name:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$folder/pubspec.yaml" | head -n 1)"
  tag="$name-v$version"
  if curl -fsS "https://pub.dev/api/packages/$name/versions/$version" > /dev/null 2>&1; then
    echo "$name $version is already on pub.dev."
    continue
  fi
  if git ls-remote --exit-code --tags origin "refs/tags/$tag" > /dev/null 2>&1; then
    echo "The tag $tag already exists: publish it by starting publish.yml on it."
    continue
  fi
  git tag "$tag"
  git push origin "refs/tags/$tag"
  gh workflow run publish.yml --ref "$tag"
  echo "Tagged $tag and started its publication."
  echo "- $tag" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
  released=$((released + 1))
done < <(bash "$here/packages.sh" list)

echo "$released package(s) released."
