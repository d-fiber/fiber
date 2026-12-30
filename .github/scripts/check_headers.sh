#!/usr/bin/env bash
set -euo pipefail

# Usage: check_headers.sh <folder>
#
# Fails when a tracked Dart or Rust file of the folder, generated or not, does not start with the Fiber header. The
# rules of tool/ci check the handwritten Dart files of every package; the packages of `strict_headers` in packages.sh
# also keep the header on their generated files, as their former repositories checked.

folder="$1"
root="$(git rev-parse --show-toplevel)"
header="$root/tool/ci/data/fiber_header.txt"
lines="$(wc -l < "$header" | tr -d ' ')"
missing=0

while IFS= read -r file; do
  if ! head -n "$lines" "$root/$file" | cmp -s - "$header"; then
    echo "missing or altered license header: $file" >&2
    missing=1
  fi
done < <(git -C "$root" ls-files -- "$folder/*.dart" "$folder/*.rs")

if [[ "$missing" -eq 0 ]]; then
  echo "Every Dart and Rust file of $folder carries the license header."
fi
exit "$missing"
