<!-- Made by Nordan -->
<p align="center">
  <img src="assets/panther.png" alt="AppleCraft logo" width="128">
</p>

<h1 align="center">AppleCraft</h1>

<p align="center">
  A native SwiftUI app for changing hidden macOS settings, managing startup items and installing apps through Homebrew.
</p>

<p align="center">
  <a href="Package.swift"><img alt="Swift 6.2" src="https://img.shields.io/badge/Swift-6.2-F05138?style=flat-square&logo=swift&logoColor=white"></a>
  <a href="#build-and-run"><img alt="macOS 26 or later" src="https://img.shields.io/badge/macOS-26%2B-26272B?style=flat-square"></a>
  <a href="#build-and-run"><img alt="Apple Silicon arm64" src="https://img.shields.io/badge/Apple%20Silicon-arm64-647400?style=flat-square"></a>
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-3a3a3a?style=flat-square"></a>
  <a href="docs/RELEASE-NOTES-0.1.0.md"><img alt="AppleCraft 0.1.0" src="https://img.shields.io/badge/release-0.1.0-647400?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://windowcraft.dev"><b>windowcraft.dev</b></a> &middot;
  <a href="https://github.com/nordandev/AppleCraft/releases/latest">Download</a> &middot;
  <a href="docs/RELEASE-NOTES-0.1.0.md">Release notes</a> &middot;
  <a href="#what-it-does">What it does</a> &middot;
  <a href="#install">Install</a> &middot;
  <a href="#privacy">Privacy</a> &middot;
  <a href="#build-and-run">Build and run</a> &middot;
  <a href="#support">Support</a> &middot;
  <a href="#license">License</a>
</p>

<p align="center">
  <img src="docs/screenshots/applications.png" alt="AppleCraft in dark mode with the Browsers category open in Applications" width="900">
</p>

<table>
  <tr>
    <td width="25%" valign="top">
      <h3>Inspect a setting</h3>
      Open "Show what changes" to see each preference key, its current value and what the switch writes.
    </td>
    <td width="25%" valign="top">
      <h3>Undo changes</h3>
      History saves the original values for Tweaks and Privacy. Restore one setting or all of them at once.
    </td>
    <td width="25%" valign="top">
      <h3>Install apps</h3>
      Pick from 76 apps in seven categories. Homebrew installs them one at a time. You can stop after the current app.
    </td>
    <td width="25%" valign="top">
      <h3>Review files</h3>
      Before you uninstall an app, choose which files in your Library to keep. The app and selected files go to the Trash.
    </td>
  </tr>
</table>

## Install

AppleCraft 0.1.0 runs on Apple Silicon Macs with macOS 26 or later.

1. Download [AppleCraft-0.1.0-arm64.dmg](https://github.com/nordandev/AppleCraft/releases/download/0.1.0/AppleCraft-0.1.0-arm64.dmg) from the [0.1.0 release](https://github.com/nordandev/AppleCraft/releases/tag/0.1.0).
2. To check the download, run `shasum -a 256 AppleCraft-0.1.0-arm64.dmg` in the download folder. Compare the result with the DMG entry in `SHA256SUMS.txt` on the release page.
3. Open the disk image, drag AppleCraft to Applications and eject the image. Open AppleCraft from Applications.

This build has an ad-hoc signature and is not notarized. macOS may block it on first launch. The ZIP on the release page is for the updater.

Only app installs and upgrades need [Homebrew](https://brew.sh/). AppleCraft looks for `/opt/homebrew/bin/brew`. If it's missing, the Applications page has a link to the Homebrew website.

## What it does

Use the sidebar search to find an app name, a setting title or a preference key. For example, `ShowPathbar` takes you to the Finder switch for the path bar.

| Page | What you can do |
| :--- | :--- |
| Applications | Select apps and click Install. Update all upgrades every outdated app in the catalog, even outside the selected category. |
| Tweaks | Change 34 settings for Finder, the Dock, Mission Control, windows, keyboard input and screenshots. |
| Privacy | Change personalized ads, crash report dialogs, the default save location for new documents and where Finder writes `.DS_Store` files. |
| Startup | Enable or disable launch agents for your account. System services are read-only. Open System Settings to manage login items. |
| Uninstall | Review apps in `/Applications` and `~/Applications` and the files that match them in your Library. |
| Battery (Beta) | Check MacBook battery health, power use and cycle count. If AppleCraft cannot read the charge limit, use Open Battery settings. |
| Cleanup (Beta) | Review caches, logs and developer files of at least 1 MB, including Xcode build data and the npm cache. |
| History | Restore the values AppleCraft saved before you changed a switch in Tweaks or Privacy. |

## Undo a change

1. In Tweaks or Privacy, click the info button next to a switch. "Show what changes" lists the keys and tells you when the change takes effect. Some switches restart Finder or the Dock. Others need you to reopen an app or log in again.
2. Change the switch. AppleCraft saves the values from before the first change. While the setting differs from its original state, you can see those values under Undo in the same info panel.
3. Open History and click Undo next to the setting, or click Undo all. If a key was absent before the change, Undo removes it.

For launch agents and the charge limit, use Startup and Battery to change them back. History covers only Tweaks and Privacy.

## Removing apps and files

Quit the app first. In Uninstall, AppleCraft selects exact matches in your Library by default. Check the list before you confirm. Deselect any data you want to keep. Helper files and shared containers start unchecked.

Cleanup starts with nothing selected. Both pages move files to the Trash. Check the contents before you empty it to reclaim space.

To remove AppleCraft itself, use History > Undo all first if you want your original settings back. In AppleCraft > Settings, choose Remove and quit and confirm. This clears preferences and saved values. Changes still in effect stay on your Mac and you lose the option to undo them. Then move `AppleCraft.app` to the Trash.

## Privacy

AppleCraft collects no telemetry. By default, it checks GitHub for a new release at startup and once a day while the window stays open. Settings > Updates defaults to Notify. Choose Off to stop scheduled checks or Install automatically to let AppleCraft replace a copy in a writable Applications folder.

The [privacy policy](PRIVACY.md) covers update checks, Homebrew and local files.

## Build and run

Use Xcode 26 or later. Run these commands from the repository root.

```sh
swift test
./packaging/bundle.sh
open dist/AppleCraft.app
```

The script builds an arm64 app with an ad-hoc signature. You can run it from `dist` or copy it to `/Applications` or `~/Applications`. See [CONTRIBUTING.md](CONTRIBUTING.md) for the test instructions.

## Support

[Report a bug or suggest a change](https://github.com/nordandev/AppleCraft/issues). For keyboard navigation and known limitations, see [Accessibility](ACCESSIBILITY.md). Report vulnerabilities privately through the [security policy](SECURITY.md).

Other projects by Nordan include [WindowCraft](https://github.com/nordandev/WindowCraft) and [TaskCraft](https://github.com/nordandev/TaskCraft).

## License

[MIT](LICENSE)

Made by Nordan.
