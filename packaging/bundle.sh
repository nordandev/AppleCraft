#!/bin/sh
# Made by Nordan
# Builds dist/AppleCraft.app. Runs on macOS only.
set -eu
cd "$(dirname "$0")/.."

app=dist/AppleCraft.app
swift build -c release --arch arm64 --product AppleCraft
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$(swift build -c release --arch arm64 --show-bin-path)/AppleCraft" "$app/Contents/MacOS/AppleCraft"
cp packaging/Info.plist "$app/Contents/Info.plist"
mkdir -p "$app/Contents/Resources"
cp packaging/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
plutil -lint "$app/Contents/Info.plist"

# Ad-hoc signature. A public release needs a Developer ID and notarization.
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
