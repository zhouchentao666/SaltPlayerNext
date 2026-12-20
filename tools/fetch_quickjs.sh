#!/usr/bin/env bash
# 拉取 quickjs-ng 源码到 native/third_party/quickjs（MIT）。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DST="$ROOT/native/third_party/quickjs"
mkdir -p "$ROOT/native/third_party"
if [ -f "$DST/quickjs.c" ]; then echo "quickjs already present"; exit 0; fi
TMP=$(mktemp -d)
curl -sSL -o "$TMP/qjs.tar.gz" "https://codeload.github.com/quickjs-ng/quickjs/tar.gz/refs/heads/master"
tar xzf "$TMP/qjs.tar.gz" -C "$TMP" 2>/dev/null || true
mv "$TMP/quickjs-master" "$DST"
rm -rf "$TMP"
echo "quickjs -> $DST"
