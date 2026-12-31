#!/usr/bin/env bash
set -euo pipefail

# Usage: setup_flutter.sh <channel> [version]
#        setup_flutter.sh resolve <channel> [version]
#
# Installs the Flutter SDK of a channel, stable or beta, at its current release or at the exact version given, and puts
# flutter and the Dart SDK it bundles on the PATH of the next steps. The release comes from the list the Flutter archive
# publishes for the runner, and the archive must match the SHA-256 of that list before it is extracted. It stands for
# subosito/flutter-action, whose own cache step is not pinned to a commit.
#
# With resolve, it only writes to $GITHUB_OUTPUT the key of that release, flutter-<platform>-<arch>-<SHA-256 of the
# archive>, for a cache of $RUNNER_TEMP/flutter-sdk. An install that finds the SDK already there, restored from that
# cache, skips the download.

mode=install
if [[ "${1:-}" == resolve ]]; then
  mode=resolve
  shift
fi
channel="$1"
version="${2:-}"

case "$RUNNER_OS" in
  Linux) platform=linux ;;
  macOS) platform=macos ;;
  Windows) platform=windows ;;
  *)
    echo "No Flutter SDK for the runner $RUNNER_OS." >&2
    exit 1
    ;;
esac
case "$RUNNER_ARCH" in
  X64) arch=x64 ;;
  ARM64) arch=arm64 ;;
  *)
    echo "No Flutter SDK for the architecture $RUNNER_ARCH." >&2
    exit 1
    ;;
esac

releases="$(curl -fsSL --retry 3 "https://storage.googleapis.com/flutter_infra_release/releases/releases_$platform.json")"
release="$(jq -c --arg channel "$channel" --arg version "$version" --arg arch "$arch" '
  .current_release[$channel] as $current
  | first(.releases[]
      | select(.channel == $channel and (.dart_sdk_arch // "x64") == $arch)
      | select(if $version == "" then .hash == $current else .version == $version end)) // empty' <<<"$releases")"
if [[ -z "$release" ]]; then
  echo "No Flutter release on $channel${version:+ at $version} for $platform $arch." >&2
  exit 1
fi

base="$(jq -r .base_url <<<"$releases")"
archive="$(jq -r .archive <<<"$release")"
sha256="$(jq -r .sha256 <<<"$release")"
target="$RUNNER_TEMP/flutter-sdk"
if [[ "$mode" == resolve ]]; then
  echo "key=flutter-$platform-$arch-$sha256" >>"$GITHUB_OUTPUT"
  exit 0
fi

download_sdk() {
  local download actual
  download="$RUNNER_TEMP/${archive##*/}"
  curl -fsSL --retry 3 -o "$download" "$base/$archive"

  # Read from stdin: with a file name that holds a backslash, as on Windows, sha256sum escapes its output.
  if command -v sha256sum >/dev/null; then
    actual="$(sha256sum <"$download" | cut -d' ' -f1)"
  else
    actual="$(shasum -a 256 <"$download" | cut -d' ' -f1)"
  fi
  if [[ "$actual" != "$sha256" ]]; then
    echo "The archive $archive has the SHA-256 $actual, not the $sha256 of the release list." >&2
    exit 1
  fi

  rm -rf "$target"
  mkdir -p "$target"
  case "$archive" in
    *.zip)
      if [[ "$platform" == windows ]]; then
        7z x -y -bd -o"$target" "$download" >/dev/null
      else
        unzip -q "$download" -d "$target"
      fi
      ;;
    *) tar -xJf "$download" -C "$target" ;;
  esac
  rm "$download"
  echo "$sha256" >"$target/.sha256"
}

if [[ -f "$target/.sha256" && "$(cat "$target/.sha256")" == "$sha256" && -x "$target/flutter/bin/flutter" ]]; then
  echo "The SDK of $archive is already in $target, restored from the cache."
else
  download_sdk
fi

sdk="$target/flutter"
pub_cache="${PUB_CACHE:-$HOME/.pub-cache}"
if [[ "$platform" == windows ]]; then
  sdk="$(cygpath -w "$sdk")"
  pub_cache="${PUB_CACHE:-$LOCALAPPDATA\\Pub\\Cache}"
fi
{
  echo "FLUTTER_ROOT=$sdk"
  echo "PUB_CACHE=$pub_cache"
} >>"$GITHUB_ENV"
{
  echo "$sdk/bin"
  echo "$sdk/bin/cache/dart-sdk/bin"
  echo "$pub_cache/bin"
} >>"$GITHUB_PATH"

"$target/flutter/bin/flutter" --version
