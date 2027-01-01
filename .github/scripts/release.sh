#!/usr/bin/env bash
set -euo pipefail

# Tags and publishes each package whose version a push to main changed.
#
#   release.sh <before>
#
# For each package whose version differs from the one of <before>, with its section at the top of its CHANGELOG.md,
# and which pub.dev does not have yet, it creates the tag <package>-v<version> on the commit of the push, then starts
# publish.yml on that tag. A tag created with the token of a workflow starts no workflow, hence the explicit start.
#
# The tag is created through the REST API and not with git push: GitHub refuses a git push of a tag, with the token of
# a workflow, on a commit whose workflow files differ from those of main, which happens as soon as a later pull request
# changing a workflow is merged before the release job runs.
#
# Every step of a release is checked: a tag or a start that fails marks that package as failed, and the script then
# exits with an error once the others are done, so the job fails and never reports a release that did not happen.
#
# The packages come dependencies first (plan.py --release-order), and publish.yml waits for the versions they need
# to be on pub.dev. A package that fails does not stop the others: the script tells which ones failed at the end.

before="$1"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$(git rev-parse --show-toplevel)"

repository="${GITHUB_REPOSITORY:?}"
sha="$(git rev-parse HEAD)"
released=0
failed=()

start() {
  local attempt
  for attempt in 1 2 3; do
    gh workflow run publish.yml --ref "$1" && return 0
    [[ "$attempt" == 3 ]] || sleep $((attempt * 5))
  done
  return 1
}

release() {
  local folder="$1" outputs changed version name tag
  outputs="$(mktemp)"
  GITHUB_OUTPUT="$outputs" bash "$here/check_release.sh" "$folder" "$before" || { rm -f "$outputs"; return 1; }
  changed="$(sed -n 's/^changed=//p' "$outputs")"
  version="$(sed -n 's/^version=//p' "$outputs")"
  rm -f "$outputs"
  [[ "$changed" == "true" ]] || return 0

  name="$(sed -n 's/^name:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$folder/pubspec.yaml" | head -n 1)"
  tag="$name-v$version"
  if curl -fsS "https://pub.dev/api/packages/$name/versions/$version" > /dev/null 2>&1; then
    echo "$name $version is already on pub.dev."
    return 0
  fi
  if git ls-remote --exit-code --tags origin "refs/tags/$tag" > /dev/null 2>&1; then
    echo "The tag $tag already exists: publish it by starting publish.yml on it."
    return 0
  fi
  if ! gh api --method POST "repos/$repository/git/refs" -f "ref=refs/tags/$tag" -f "sha=$sha" > /dev/null; then
    echo "::error::Could not create the tag $tag on $sha."
    return 1
  fi
  if ! start "$tag"; then
    echo "::error::Created the tag $tag, but could not start publish.yml on it: start it by hand."
    return 1
  fi
  echo "Tagged $tag and started its publication."
  echo "- $tag" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
  released=$((released + 1))
}

while IFS=$'\t' read -r folder _; do
  if ! release "$folder"; then
    echo "::error::The release of $folder failed."
    failed+=("$folder")
  fi
done < <(python3 "$here/plan.py" --release-order)

echo "$released package(s) released."
if [[ "${#failed[@]}" -gt 0 ]]; then
  echo "The release of ${failed[*]} failed." >&2
  exit 1
fi
