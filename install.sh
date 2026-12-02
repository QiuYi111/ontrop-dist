#!/bin/sh
# GitHub-free ontrop installer: all downloads come from jsDelivr.
set -eu
# Pinned only when ONTROP_VERSION is set; otherwise resolve the newest tag.
VERSION="${ONTROP_VERSION:-}"
DIST_REPO="QiuYi111/ontrop-dist"
PREFIX="${ONTROP_PREFIX:-$HOME/.local}"
case "$(uname -s)" in Darwin) ;; *) echo "ontrop: macOS only" >&2; exit 1;; esac
case "$(uname -m)" in arm64) ARCH=arm64;; x86_64) ARCH=x86_64;; *) echo "unsupported arch" >&2; exit 1;; esac
resolve_latest() {
  # jsDelivr lists every published tag, newest first; no api.github.com call.
  tag=$(curl -fsSL --max-time 30 "https://data.jsdelivr.com/v1/package/gh/$DIST_REPO" 2>/dev/null \
        | tr -d ' \t' \
        | sed -n 's/^"\([0-9][0-9.]*\)",*$/\1/p' \
        | head -n 1)
  case "$tag" in
    [0-9]*) printf 'v%s\n' "$tag"; return 0 ;;
  esac
  return 1
}

if [ -z "$VERSION" ]; then
  VERSION=$(resolve_latest) || { echo "ontrop: could not resolve the latest tag; set ONTROP_VERSION=v0.6.1" >&2; exit 1; }
fi
case "$VERSION" in
  v[0-9]*) ;;
  [0-9]*) VERSION="v$VERSION" ;;
  *) echo "ontrop: invalid version: $VERSION (expected v0.6.1 or 0.6.1)" >&2; exit 1 ;;
esac
VER=${VERSION#v}
BASE="https://cdn.jsdelivr.net/gh/$DIST_REPO@$VERSION"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/ontrop-cdn.XXXXXX")
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
ASSET="ontrop-$VER-macos-$ARCH.tar.gz"
echo "downloading ontrop $VER ($ARCH, jsdelivr)..."
curl -fsSL --max-time 90 "$BASE/$ASSET" -o "$TMP/$ASSET"
curl -fsSL --max-time 30 "$BASE/SHA256SUMS" -o "$TMP/SHA256SUMS"
( cd "$TMP" && grep " $ASSET\$" SHA256SUMS | shasum -a 256 -c - >/dev/null )
tar -xzf "$TMP/$ASSET" -C "$TMP"
mkdir -p "$PREFIX/bin"
install -m 755 "$TMP/ontrop-$VER-macos-$ARCH/ontrop" "$PREFIX/bin/ontrop"
xattr -d com.apple.quarantine "$PREFIX/bin/ontrop" 2>/dev/null || true
if [ -d "$TMP/ontrop-$VER-macos-$ARCH/src" ]; then
  mkdir -p "$PREFIX/share/ontrop"
  rm -rf "$PREFIX/share/ontrop/src"
  cp -R "$TMP/ontrop-$VER-macos-$ARCH/src" "$PREFIX/share/ontrop/src"
fi
echo "installed: $PREFIX/bin/ontrop"
"$PREFIX/bin/ontrop" --version
case ":$PATH:" in
  *":$PREFIX/bin:"*) echo "run: ontrop" ;;
  *) echo "add to PATH: export PATH=\"$PREFIX/bin:\$PATH\"" ;;
esac
