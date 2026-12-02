#!/bin/bash
# Builds Lara.app into build/. Usage: scripts/build-app.sh [debug|release]
# Signs ad-hoc unless LARA_SIGN_ID names a signing certificate in your keychain
# (a stable certificate keeps macOS permissions from resetting after each build).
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
sed "s/__VERSION__/$VERSION/g" Resources/Info.plist > "$APP/Contents/Info.plist"
codesign --force --deep --sign "${LARA_SIGN_ID:--}" "$APP"
echo "$PWD/$APP"
