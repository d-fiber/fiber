#!/bin/sh
set -eu

tool=fiber
repository="${FIBER_REPOSITORY:-d-fiber/fiber}"
download_base="${FIBER_DOWNLOAD_BASE:-https://github.com/$repository/releases/download}"
api_base="${FIBER_API_BASE:-https://api.github.com}"
version="${FIBER_VERSION:-}"
root="${FIBER_HOME:-$HOME/.$tool}"

fail() {
  echo "$tool install: $1" >&2
  exit 1
}

case "$(uname -s)" in
  Darwin) os=macos ;;
  Linux) os=linux ;;
  *) fail "no build of $tool for $(uname -s); on Windows, run install.ps1" ;;
esac

case "$(uname -m)" in
  arm64 | aarch64) arch=arm64 ;;
  x86_64 | amd64) arch=x64 ;;
  *) fail "no build of $tool for the processor $(uname -m)" ;;
esac

if [ "$os" = macos ] && [ "$arch" = x64 ] && [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || echo 0)" = 1 ]; then
  arch=arm64
fi

command -v curl >/dev/null || fail "curl is needed to download $tool"
command -v tar >/dev/null || fail "tar is needed to unpack $tool"
if command -v sha256sum >/dev/null; then
  checksum() { sha256sum "$1" | cut -d' ' -f1; }
elif command -v shasum >/dev/null; then
  checksum() { shasum -a 256 "$1" | cut -d' ' -f1; }
else
  fail "sha256sum or shasum is needed to check the download"
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT INT TERM

newest_version() {
  url="$api_base/repos/$repository/git/matching-refs/tags/$tool-v"
  status=$(curl -s -L -o "$work/refs.json" -D "$work/headers" -w '%{http_code}' \
    -H 'Accept: application/vnd.github+json' "$url") ||
    fail "GitHub cannot be reached ($url): check the network, or set FIBER_VERSION"
  case "$status" in
    200) ;;
    403 | 429)
      if grep -qi '^x-ratelimit-remaining: *0' "$work/headers"; then
        reset=$(sed -n 's/^[Xx]-[Rr]ate[Ll]imit-[Rr]eset: *\([0-9]*\).*/\1/p' "$work/headers" | head -n 1)
        fail "GitHub limits the requests of this network, and resets the limit at the Unix time ${reset:-unknown}: try again then, or set FIBER_VERSION to the version to install"
      fi
      fail "GitHub refused to list the releases of $repository (HTTP $status): try again later, or set FIBER_VERSION"
      ;;
    404) fail "$repository has no release of $tool" ;;
    *) fail "GitHub answered HTTP $status for the releases of $repository: try again later, or set FIBER_VERSION" ;;
  esac
  tr ',' '\n' < "$work/refs.json" |
    sed -n "s#^[[{[:space:]]*\"ref\": *\"refs/tags/$tool-v\\([0-9][0-9]*\\.[0-9][0-9]*\\.[0-9][0-9]*\\)\".*#\\1#p" |
    sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1
}

if [ -z "$version" ]; then
  version=$(newest_version)
  [ -n "$version" ] || fail "$repository has no release of $tool yet"
fi
version=${version#"$tool"-v}
version=${version#v}
tag="$tool-v$version"
archive="$tool-$os-$arch.tar.gz"

download() {
  curl -fsL -o "$work/$1" "$download_base/$tag/$1" ||
    fail "$1 cannot be downloaded from $download_base/$tag: check that the release $tag exists and has a build for $os-$arch"
}

echo "Downloading $tool $version for $os-$arch..."
download SHA256SUMS
download "$archive"

expected=$(awk -v name="$archive" '$2 == name { print $1 }' "$work/SHA256SUMS")
[ -n "$expected" ] || fail "the release $tag has no build for $os-$arch"
actual=$(checksum "$work/$archive")
[ "$expected" = "$actual" ] || fail "$archive does not match its SHA-256 in SHA256SUMS; nothing was installed"

mkdir -p "$work/bundle"
tar -xzf "$work/$archive" -C "$work/bundle"
[ -f "$work/bundle/bin/$tool" ] || fail "$archive holds no bin/$tool; nothing was installed"

mkdir -p "$root/bin" "$root/lib"
(cd "$work/bundle" && find bin lib -type f 2>/dev/null | sort) > "$work/files"
while IFS= read -r file; do
  mkdir -p "$root/$(dirname "$file")"
  chmod 755 "$work/bundle/$file"
  mv -f "$work/bundle/$file" "$root/$file"
done < "$work/files"

installed=$("$root/bin/$tool" --version)
echo "$tool $installed is installed in $root/bin/$tool."

case ":$PATH:" in
  *":$root/bin:"*) ;;
  *)
    echo
    echo "Add it to your PATH, in ~/.zshrc, ~/.bashrc or the profile of your shell:"
    echo
    echo "  export PATH=\"$root/bin:\$PATH\""
    ;;
esac
