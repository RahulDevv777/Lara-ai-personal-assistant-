#!/bin/zsh
# Installs Lara's phone engine (optional). It is a separate program with its own licence (phone-helper/LICENSE).
# Run once; Lara finds it in ~/Library/Application Support/Lara/phone. Without it, nothing about phone calls starts.
set -e
cd "$(dirname "$0")/../phone-helper"
[ -d SDK/pkg/XCF ] || ./fetch-sdk.sh
swift build -c release 2>&1 | tail -3
out="$HOME/Library/Application Support/Lara/phone"
rm -rf "$out"; mkdir -p "$out"
cp .build/release/lara-phone-helper "$out/"
cp -R .build/release/*.framework "$out/"
cp LICENSE "$out/LICENSE"
echo "Phone engine installed. In Lara: Settings, Phone."
