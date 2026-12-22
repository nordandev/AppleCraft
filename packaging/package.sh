#!/bin/bash
# Made by Nordan
# Package a local build and check both copies before publishing either one.
set -euo pipefail
cd "$(dirname "$0")/.."
./packaging/bundle.sh
cd dist
app=AppleCraft.app
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ "$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")" == "$version" ]]
[[ "$(lipo -archs "$app/Contents/MacOS/AppleCraft")" == arm64 ]]
if [[ "${GITHUB_REF_TYPE:-}" == tag ]]; then
    [[ "$GITHUB_REF_NAME" == "$version" ]]
fi

base="AppleCraft-$version-arm64"
stage=$(mktemp -d)
mount="$stage/mount"
cleanup() {
    if [[ -d "$mount/$app" ]]; then
        hdiutil detach "$mount" || return 1
    fi
    rm -rf "$stage"
}
trap cleanup EXIT

mkdir "$stage/image"
ditto "$app" "$stage/image/$app"
ln -s /Applications "$stage/image/Applications"
hdiutil create -ov -format UDZO -fs HFS+ -volname AppleCraft -srcfolder "$stage/image" "$base.dmg"
hdiutil verify "$base.dmg"
hdiutil attach -readonly -nobrowse -mountpoint "$mount" "$base.dmg"
[[ "$(readlink "$mount/Applications")" == /Applications ]]
ditto -c -k --keepParent "$app" "$base.zip"
ditto -x -k "$base.zip" "$stage/archive"
for copy in "$mount/$app" "$stage/archive/$app"; do
    codesign --verify --deep --strict "$copy"
    diff -r "$app/Contents" "$copy/Contents"
done
shasum -a 256 "$base.dmg" "$base.zip" > SHA256SUMS.txt
shasum -a 256 -c SHA256SUMS.txt
