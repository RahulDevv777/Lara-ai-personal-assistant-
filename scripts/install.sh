#!/bin/zsh
# The only way Lara gets installed: every test (each old bug has one) must pass three runs in a row,
# then a release build replaces /Applications/Lara.app. See BUGS.md and docs/RELEASE_CHECKLIST.md.
set -e
cd "$(dirname "$0")/.."
scripts/check-mic-lock.sh || { echo "NOT INSTALLED: mic files are locked (BUG-01)."; exit 1; }
for i in 1 2 3; do
  if ! swift test > /tmp/lara-check.txt 2>&1 || grep -q "✘" /tmp/lara-check.txt; then
    echo "NOT INSTALLED: tests failed on run $i:"; grep -E "✘|error:" /tmp/lara-check.txt | head -20; exit 1
  fi
done
grep "Test run with" /tmp/lara-check.txt
scripts/build-app.sh release > /tmp/lara-build.txt 2>&1 || { echo "NOT INSTALLED: build failed"; tail -20 /tmp/lara-build.txt; exit 1; }
osascript -e 'quit app "Lara"' 2>/dev/null || true
sleep 1
rm -rf /Applications/Lara.app
cp -R build/Lara.app /Applications/
open /Applications/Lara.app
echo "Installed and started."
