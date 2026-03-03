# expo-cli-simulator-launchservices-repro

Minimal reproducible example for an Expo CLI false-negative on iOS prerequisites.

## Problem

`expo run:ios --device` can fail with:

> Can't determine id of Simulator app; the Simulator is most likely not installed on this machine.

This can happen even when:

- a physical iPhone is connected
- Xcode is correctly selected
- Simulator.app exists at the active Xcode path

The root cause is that Simulator detection relies on AppleScript LaunchServices lookup by app name (`id of app "Simulator"`), which can fail when LaunchServices registration is stale.

## Repro script

This repository contains a deterministic script that:

1. unregisters `Simulator.app` from LaunchServices
2. demonstrates AppleScript lookup failure
3. verifies Simulator still exists by reading `CFBundleIdentifier` from `Info.plist`
4. re-registers Simulator.app on exit (automatic cleanup)

```bash
bash repro.sh
```

## Expected output

You should see:

- AppleScript failure: `Can’t get application "Simulator"`
- fallback bundle id: `com.apple.iphonesimulator` (or `com.apple.CoreSimulator.SimulatorTrampoline`)
- final success line confirming reproduction

## Safety

The script only unregisters/re-registers LaunchServices metadata for `Simulator.app` and restores registration automatically with a shell trap.
