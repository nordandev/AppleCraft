<!-- Made by Nordan -->
# AppleCraft release checklist

## 0.1.0

This is the first SwiftUI build for Apple Silicon on macOS 26 or later. It uses an ad-hoc signature. It has no Developer ID or notarization. The private repository requires a signed-in download. The updater does not authenticate to GitHub.

CI runs on a disposable Mac. The [VM test plan](VM-TEST-PLAN.md) covers interactive checks. Record CI, manual VM and hardware results separately. A local ZIP replacement does not test a download from a published release. A runner without a battery cannot test a MacBook charge limit.

## Before the tag

1. Use a new version for each release. Match both version fields in [Info.plist](../packaging/Info.plist) to the numeric tag. Update the [README](../README.md), [changelog](../CHANGELOG.md) and release notes.
2. Run `swift test` and `bash packaging/package.sh` on macOS. The package script builds the app once, checks arm64 and the bundle versions, then compares the signed app with the copies in the disk image and ZIP.
3. Check the [CI workflow](../.github/workflows/ci.yml) for the exact commit on `main`. Check the live test results and the install and launch step. Investigate failures before tagging.
4. Record any untested paths in the release notes. For public distribution, review signing and notarization before publishing.

## Publish and verify

1. Push the approved numeric tag on the tested commit. The [release workflow](../.github/workflows/release.yml) runs CI again and publishes the verified artifact after checking its hashes.
2. Check the `check-downloads` job. A fresh macOS runner downloads the published files, verifies both checksums and the signature in the ZIP, then installs the app from the DMG, opens it, quits and removes the installed copy.
3. Download the DMG, ZIP and `SHA256SUMS.txt` from the release. Check both hashes locally. For later releases, check the upgrade from the previous release in a VM and verify that History still works.
