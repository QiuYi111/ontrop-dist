#!/bin/sh
# GitHub-free ontrop installer: all downloads come from jsDelivr.
set -eu
VERSION="0.4.2"
BASE="https://cdn.jsdelivr.net/gh/QiuYi111/ontrop-dist@main"
PREFIX="${ONTROP_PREFIX:-$HOME/.local}"
case "$(uname -s)" in Darwin) ;; *) echo "ontrop: macOS only" >&2; exit 1;; esac
case "$(uname -m)" in arm64) ARCH=arm64;; x86_64) ARCH=x86_64;; *) echo "unsupported arch" >&2; exit 1;; esac
TMP=$(mktemp -d "${TMPDIR:-/tmp}/ontrop-cdn.XXXXXX")
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
ASSET="ontrop-$VERSION-macos-$ARCH.tar.gz"
echo "downloading ontrop $VERSION ($ARCH, jsdelivr)..."
curl -fsSL --max-time 90 "$BASE/$ASSET" -o "$TMP/$ASSET"
curl -fsSL --max-time 30 "$BASE/SHA256SUMS" -o "$TMP/SHA256SUMS"
( cd "$TMP" && grep " $ASSET\$" SHA256SUMS | shasum -a 256 -c - >/dev/null )
tar -xzf "$TMP/$ASSET" -C "$TMP"
mkdir -p "$PREFIX/bin"
install -m 755 "$TMP/ontrop-$VERSION-macos-$ARCH/ontrop" "$PREFIX/bin/ontrop"
xattr -d com.apple.quarantine "$PREFIX/bin/ontrop" 2>/dev/null || true
if [ -d "$TMP/ontrop-$VERSION-macos-$ARCH/src" ]; then
  mkdir -p "$PREFIX/share/ontrop"
  rm -rf "$PREFIX/share/ontrop/src"
  cp -R "$TMP/ontrop-$VERSION-macos-$ARCH/src" "$PREFIX/share/ontrop/src"
fi
echo "installed: $PREFIX/bin/ontrop"
"$PREFIX/bin/ontrop" --version
case ":$PATH:" in
  *":$PREFIX/bin:"*) echo "run: ontrop" ;;
  *) echo "add to PATH: export PATH=\"$PREFIX/bin:\$PATH\"" ;;
esac
