<!-- Made by Nordan -->
# AppleCraft privacy policy

AppleCraft collects no telemetry and sends no crash reports to Nordan. The Privacy page changes macOS preferences. For example, hiding a crash report dialog changes what you see when an app crashes.

## What stays on your Mac

AppleCraft reads the preferences behind the switches in Tweaks and Privacy. Before the first change, it saves the original values in `~/Library/Application Support/dev.nordan.AppleCraft/originals.plist`. History uses this file for Undo.

AppleCraft uses macOS preferences for appearance, update mode and the last page you visited. It also remembers the last version it tried to install automatically.

Startup reads launch agent and daemon property lists. Uninstall reads app names, versions and bundle identifiers and looks for matching files in your Library. Cleanup measures local caches and logs. Battery reads power information on your Mac. AppleCraft does not send these lists or readings to GitHub.

## Network requests

The default update mode is Notify. At startup and every 24 hours while the main window stays open, AppleCraft asks GitHub for the latest stable release of `nordandev/AppleCraft`. GitHub receives your IP address and request headers. AppleCraft sets its user agent to `AppleCraft` and uses a temporary session without a cookie store or URL cache.

In Settings > Updates, choose Off to stop automatic checks. Check now still makes a request. The app sends no GitHub credentials. A private release that requires sign-in will not appear in the app.

When you click Install or choose Install automatically, AppleCraft downloads the release ZIP and `SHA256SUMS.txt` to check the archive. It unpacks the update in a temporary directory, checks the bundle ID, version and signature, then replaces the installed copy. If the current copy has a signing team ID, the new one must match. The temporary directory is removed after the attempt.

Applications runs `brew list` and `brew outdated` to check installed casks. Homebrew can contact its servers during these checks. When you select apps to install or upgrade, Homebrew downloads packages from their distributors. The AppleCraft update preference has no effect on Homebrew.

## Remove saved data

Use History > Undo all first if you want to restore the saved settings. Settings > Remove and quit deletes AppleCraft's saved originals and preferences. It leaves installed apps, startup choices and other system changes in place.

Before sharing logs or screenshots, remove account names and private paths. For a possible data leak, follow [SECURITY.md](SECURITY.md).
