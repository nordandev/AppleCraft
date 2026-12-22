#!/bin/bash
# Made by Nordan
set -euo pipefail
[[ "$APPLECRAFT_VM" == 1 && "$RUNNER_ENVIRONMENT" == github-hosted ]]
cd "$(dirname "$0")/../.."
swiftc -parse-as-library .github/ci/launch.swift -o "$RUNNER_TEMP/launch"
app="$HOME/Applications/AppleCraft.app"
[[ ! -e "$app" ]]
mkdir -p "$HOME/Applications"
mount="$RUNNER_TEMP/AppleCraft-volume"
hdiutil attach -readonly -nobrowse -mountpoint "$mount" dist/AppleCraft-*-arm64.dmg
ditto "$mount/AppleCraft.app" "$app"
hdiutil detach "$mount"
codesign --verify --strict --deep "$app"
"$RUNNER_TEMP/launch" "$app"
mv "$app" "$RUNNER_TEMP/AppleCraft-removed.app"
[[ ! -e "$app" ]]
