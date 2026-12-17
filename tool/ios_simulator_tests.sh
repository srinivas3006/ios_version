#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Simulator installation and XCTest require Xcode, but no Apple account.
DEVICE_ID=$(xcrun simctl list devices available --json | python3 -c '
import json, sys
devices = [d for group in json.load(sys.stdin)["devices"].values() for d in group
           if d.get("isAvailable") and "iPhone" in d["name"]]
if not devices:
    sys.exit("No available iPhone simulator. Install an iOS runtime in Xcode.")
devices.sort(key=lambda d: d["state"] != "Booted")
print(devices[0]["udid"])
')
xcodebuild test \
  -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Debug \
  -destination "platform=iOS Simulator,id=$DEVICE_ID" \
  -resultBundlePath "build/ios/native-tests-$(date +%s).xcresult" \
  CODE_SIGNING_ALLOWED=NO
