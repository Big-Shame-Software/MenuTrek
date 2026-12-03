#!/bin/bash
# The only way to make a shippable MenuTrek build (bss-release recipe).
#   - removes the old product first, so a failed build can never leave an old app behind;
#   - builds Release under /Users/Shared/bss-release (outside the home folder), with the prefix maps below, so no source
#     path or user name is left in the binary; coverage off; ad hoc signing (project.yml); no team;
#   - stops with the build's own exit status if the build fails (the log is printed);
#   - ends with bss-check --app on the new product, and stops if the gate fails (skipped where it isn't installed).
# Debug builds keep source paths and are never shipped. --clean also removes the derived folder first.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK=/Users/Shared/bss-release/MenuTrek
DERIVED="$WORK/derived"
APP="$DERIVED/Build/Products/Release/MenuTrek.app"
LOG="$WORK/release-build.log"
GATE="$HOME/.claude/skills/bss-release/scripts/bss-check.sh"

mkdir -p "$WORK"
if [ "${1:-}" = "--clean" ]; then
    rm -rf "$DERIVED"
fi
rm -rf "$APP"

cd "$ROOT"
xcodegen generate >/dev/null

PREFIX="-debug-prefix-map $HOME=/src -debug-prefix-map $ROOT=/src -debug-prefix-map $(dirname "$ROOT")=/src"
CPREFIX="-fdebug-prefix-map=$HOME=/src -fdebug-prefix-map=$ROOT=/src -fdebug-prefix-map=$(dirname "$ROOT")=/src"

set +e
xcodebuild -project MenuTrek.xcodeproj -scheme MenuTrek -configuration Release \
    -derivedDataPath "$DERIVED" \
    CLANG_ENABLE_CODE_COVERAGE=NO DEBUG_INFORMATION_FORMAT=dwarf \
    OTHER_SWIFT_FLAGS="$PREFIX" OTHER_CFLAGS="$CPREFIX" \
    build > "$LOG" 2>&1
STATUS=$?
set -e
if [ "$STATUS" -ne 0 ]; then
    rm -rf "$APP"                                   # a failed build leaves a partial bundle; never keep it
    grep -E "error:" "$LOG" | head -20 >&2 || true
    echo "release-build: xcodebuild failed (exit $STATUS); log at $LOG" >&2
    exit "$STATUS"
fi
grep -E "BUILD SUCCEEDED" "$LOG" >/dev/null || { echo "release-build: no BUILD SUCCEEDED in $LOG" >&2; exit 1; }
[ -d "$APP" ] || { echo "release-build: the build reported success but there is no product at $APP" >&2; exit 1; }

if [ -x "$GATE" ]; then
    echo "release-build: gate on $APP"
    "$GATE" "$ROOT" --app "$APP"
else
    echo "release-build: built $APP (the maintainers' identity gate isn't installed here, so it was skipped)"
fi
