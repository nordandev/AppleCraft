<!-- Made by Nordan -->
<p align="center">
  <img src="assets/panther.png" alt="AppleCraft logo" width="128">
</p>

<h1 align="center">AppleCraft</h1>

<p align="center">
  Set up macOS, install apps and change hidden system settings.
</p>

AppleCraft is a Mac app written in Swift with SwiftUI. It is in early development and there is no download yet. It targets Apple Silicon Macs with macOS 26 or later.

| Page | What it does |
| :--- | :--- |
| Applications | Installs and updates apps through Homebrew |
| Tweaks | Hidden settings of Finder, the Dock, windows, the keyboard and screenshots |
| Privacy | Ads, crash reports, iCloud documents and .DS_Store files |
| Startup | Turns launch agents of other apps on and off |
| Uninstall | Moves an app and its files in your Library to the Trash |
| Battery (Beta) | Charge, power, temperature, health, cycles and the charge limit |
| Cleanup (Beta) | Moves caches and logs to the Trash |
| History | Settings AppleCraft changed, with Undo |

AppleCraft saves the original value of a setting before the first change, and Undo puts it back. The saved values are in `~/Library/Application Support/dev.nordan.AppleCraft`. Settings has a button that removes them.

## Updates

AppleCraft asks GitHub for a new release when it starts and once a day while its window is open. By default it only tells you about one. In Settings you can let it install updates by itself or turn the check off. An update is installed only if its SHA-256 matches the release, and only when AppleCraft is in an Applications folder.

## Build

You need Xcode 26 or later.

```sh
swift test
./packaging/bundle.sh
```

The script builds `dist/AppleCraft.app` with an ad-hoc signature. [CONTRIBUTING.md](CONTRIBUTING.md) has the rules for pull requests.

## License

[MIT](LICENSE)
