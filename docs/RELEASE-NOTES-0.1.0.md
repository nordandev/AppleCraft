<!-- Made by Nordan -->
# AppleCraft 0.1.0

AppleCraft is a SwiftUI app for Apple Silicon Macs running macOS 26 or later.

## Install

Download `AppleCraft-0.1.0-arm64.dmg`. In the download folder, run `shasum -a 256 AppleCraft-0.1.0-arm64.dmg` and compare the result with its entry in `SHA256SUMS.txt`. Open the disk image, drag AppleCraft to Applications and eject the image.

This build has an ad-hoc signature. It has no Developer ID or notarization, so macOS may block it on first launch. `AppleCraft-0.1.0-arm64.zip` contains the same app for the updater.

## What's in this version

- Applications lists 76 apps in seven categories. Installing and updating them requires Homebrew at `/opt/homebrew/bin/brew`.
- Tweaks and Privacy have 39 switches. Click the info button to see each preference key and when the change takes effect. History can restore one setting or all of them.
- Startup manages launch agents for your account. Uninstall lets you review an app's Library files before moving them to the Trash.
- Battery and Cleanup are in beta. The charge limit depends on the Mac and macOS version. Check the files you selected before you empty the Trash.

By default, AppleCraft checks GitHub for updates and shows a notice. Settings > Updates also lets you disable checks or install updates automatically. Private releases require manual downloads.

## Known limits

History covers only Tweaks and Privacy. Use Undo all before Remove and quit if you want to restore the saved settings. Changing the charge limit on a MacBook and upgrading from an earlier published version have not been tested.
