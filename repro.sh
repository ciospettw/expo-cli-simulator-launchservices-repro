#!/usr/bin/env bash
set -euo pipefail

LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
XCODE_DEVELOPER_DIR="$(xcode-select --print-path)"
SIMULATOR_APP="$XCODE_DEVELOPER_DIR/Applications/Simulator.app"
SIMULATOR_INFO_PLIST="$SIMULATOR_APP/Contents/Info.plist"

if [[ ! -x "$LSREGISTER" ]]; then
  echo "ERROR: lsregister not found at: $LSREGISTER" >&2
  exit 1
fi

if [[ ! -d "$SIMULATOR_APP" ]]; then
  echo "ERROR: Simulator.app not found at: $SIMULATOR_APP" >&2
  exit 1
fi

re_register() {
  "$LSREGISTER" -f "$SIMULATOR_APP" >/dev/null 2>&1 || true
}

cleanup() {
  re_register
}
trap cleanup EXIT

echo "== Environment =="
echo "Xcode Developer dir: $XCODE_DEVELOPER_DIR"
echo "Simulator.app:      $SIMULATOR_APP"
echo

echo "== Baseline (usually succeeds) =="
if osascript -e 'id of app "Simulator"' >/dev/null 2>&1; then
  echo "AppleScript lookup: PASS"
else
  echo "AppleScript lookup: FAIL (already not registered)"
fi
echo

echo "== Step 1: Unregister Simulator.app from LaunchServices =="
"$LSREGISTER" -u "$SIMULATOR_APP" >/dev/null 2>&1 || true

echo "== Step 2: Reproduce failure in current Expo logic =="
APPLE_SCRIPT_OUTPUT=""
if APPLE_SCRIPT_OUTPUT="$(osascript -e 'id of app "Simulator"' 2>&1)"; then
  echo "UNEXPECTED: AppleScript still resolved Simulator app id: $APPLE_SCRIPT_OUTPUT"
  echo "This machine did not reproduce the stale LaunchServices state."
  exit 2
else
  echo "Expected failure from AppleScript lookup:"
  echo "$APPLE_SCRIPT_OUTPUT"
fi
echo

echo "== Step 3: Verify Simulator actually exists via Xcode path fallback =="
BUNDLE_ID="$(defaults read "$SIMULATOR_INFO_PLIST" CFBundleIdentifier 2>/dev/null || true)"
if [[ -z "$BUNDLE_ID" ]]; then
  echo "ERROR: Could not read CFBundleIdentifier from $SIMULATOR_INFO_PLIST" >&2
  exit 3
fi

echo "Fallback bundle id: $BUNDLE_ID"
if [[ "$BUNDLE_ID" != "com.apple.iphonesimulator" && "$BUNDLE_ID" != "com.apple.CoreSimulator.SimulatorTrampoline" ]]; then
  echo "ERROR: Unexpected Simulator bundle id: $BUNDLE_ID" >&2
  exit 4
fi

echo
echo "✅ Reproduced: LaunchServices lookup failed while Simulator.app exists and has a valid bundle id."
echo "Cleanup: Simulator.app will be re-registered automatically on exit."
