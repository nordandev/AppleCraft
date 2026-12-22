#!/bin/sh
# Made by Nordan
# Builds dist/AppleCraft.app. Runs on macOS only.
set -eu
cd "$(dirname "$0")/.."

target=aarch64-apple-darwin
version=$(sed -n 's/^version = "\(.*\)"$/\1/p' Cargo.toml | head -n 1)
app=dist/AppleCraft.app

# Keep in step with LSMinimumSystemVersion in Info.plist.
export MACOSX_DEPLOYMENT_TARGET=15.0
cargo build --release --locked --target "$target"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "target/$target/release/applecraft" "$app/Contents/MacOS/applecraft"
sed "s/@VERSION@/$version/g" packaging/Info.plist > "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"

# Ad-hoc signature. A public release needs a Developer ID and notarization.
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "$app $version"
