#!/bin/bash
# Builds Lara.app into build/. Usage: scripts/build-app.sh [debug|release]
# Always signs with the same certificate, "Lara Dev" (or LARA_SIGN_ID), so macOS keeps the
# permissions after each build (BUG-02). Never falls back to ad-hoc: a missing certificate fails the build.
set -euo pipefail
cd "$(dirname "$0")/.."
CONFIG="${1:-release}"
swift build -c "$CONFIG" --product Lara
BIN="$(swift build -c "$CONFIG" --show-bin-path)"
APP="build/Lara.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/Lara" "$APP/Contents/MacOS/Lara"
# Package resources (model configs etc.) built by dependencies.
for b in "$BIN"/*.bundle; do [ -e "$b" ] && cp -R "$b" "$APP/Contents/Resources/"; done
VERSION="$(tr -d '[:space:]' < VERSION)"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Resources/lara-wake.wav Resources/lara-sleep.wav "$APP/Contents/Resources/"
sed "s/__VERSION__/$VERSION/g" Resources/Info.plist > "$APP/Contents/Info.plist"
codesign --force --deep --sign "${LARA_SIGN_ID:-Lara Dev}" "$APP"
# BUG-02 check: macOS must see a certificate here, not a per-build hash.
codesign -d -r- "$APP" 2>&1 | grep -q "certificate leaf" || { echo "BUG-02: $APP is not signed with a stable certificate."; exit 1; }
echo "$PWD/$APP"
