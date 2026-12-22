<!-- Made by Nordan -->
# Contributing to AppleCraft

Send one change per pull request. Describe the problem and how you checked the fix. Follow the [code of conduct](CODE_OF_CONDUCT.md) and report vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

## Build and test

Use an Apple Silicon Mac with macOS 26 or later and Xcode 26 or later. [Package.swift](Package.swift) uses Swift tools 6.2. Run these commands at the repository root with `APPLECRAFT_VM` unset.

```sh
swift test
./packaging/bundle.sh
```

The [bundle script](packaging/bundle.sh) replaces `dist/AppleCraft.app`, checks the property list and verifies the ad-hoc signature. See the [release checklist](docs/RELEASE-CHECKLIST.md) for distribution builds.

CI also compiles the app and test targets with Xcode 26.0 on a separate runner. This checks compatibility with Swift 6.2. The tests and the app run on macOS 26.

## Where to make a change

| Path | Contents |
| :--- | :--- |
| [Sources/AppleCraft](Sources/AppleCraft) | SwiftUI views, the shared model and the theme |
| [Sources/AppleCraftCore](Sources/AppleCraftCore) | macOS preferences, file operations, Homebrew, startup items, battery readings and updates |
| [Tests/AppleCraftCoreTests](Tests/AppleCraftCoreTests) | Unit tests and the VM-only `LiveTests` suite |
| [packaging](packaging) | Bundle metadata, icon and build script |

For a new switch, give it a stable ID in [Settings.swift](Sources/AppleCraftCore/Settings.swift). List every preference key it writes and when the change takes effect. History uses the ID to find the original values. Keep existing IDs and key mappings compatible with saved data. Test Undo with an existing value and with a missing key.

For a new app, check the cask name in [Homebrew.swift](Sources/AppleCraftCore/Homebrew.swift). Leave out installers that need a password prompt in a terminal.

## Tests that change macOS

Keep ordinary tests independent of the user's preferences and installed apps. Use sample data for parsing and file matching. Put tests that write macOS settings or move files to the Trash in `LiveTests`.

Only run this command inside a disposable macOS virtual machine.

```sh
APPLECRAFT_VM=1 swift test
```

The suite changes and restores preferences, toggles a test launch agent and moves a test app and its files to the Trash. If Homebrew is available, it also checks the catalog. The [CI workflow](.github/workflows/ci.yml) runs the suite on a macOS runner. See the [VM test plan](docs/VM-TEST-PLAN.md) for manual checks.

## Before you submit

- Give the macOS and Xcode versions, commands and results. Say what you skipped. Report VM and hardware checks separately.
- For interface changes, check both appearances and [keyboard navigation](ACCESSIBILITY.md). Remove usernames and private paths from screenshots.
- List any new files, preferences or launch agents. Make sure Settings > Remove and quit removes everything AppleCraft creates for itself. Keep user data and changes the user chose to keep.
- Update the [privacy policy](PRIVACY.md) if a change affects local storage or network requests. Add user-visible changes to the [changelog](CHANGELOG.md).
