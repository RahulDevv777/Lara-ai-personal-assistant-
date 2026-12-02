#!/bin/zsh
# The listening code the owner accepted is locked (BUGS.md BUG-01). Fails if it differs from tag mic-locked-v1.
cd "$(dirname "$0")/.."
LOCKED=(Sources/LaraMac/Session/TurnCoordinator.swift Sources/LaraMac/Audio Sources/LaraMac/Hotkey)
if ! git rev-parse -q --verify refs/tags/mic-locked-v1 >/dev/null; then
  echo "MIC LOCK: tag mic-locked-v1 is missing."; exit 1
fi
changed=$( { git diff --name-only refs/tags/mic-locked-v1 -- $LOCKED; git ls-files --others --exclude-standard -- $LOCKED; } )
if [[ -n "$changed" ]]; then
  if [[ "$MIC_CHANGE_APPROVED" == 1 ]]; then echo "MIC LOCK: changed with the owner's OK:"; echo "$changed"; exit 0; fi
  echo "MIC LOCK: the locked mic files changed:"; echo "$changed"
  echo "Undo: git checkout mic-locked-v1 -- $LOCKED"; exit 1
fi
echo "MIC LOCK: ok"
