<!-- Made by Nordan -->
# Testing AppleCraft on a disposable Mac

Use a fresh macOS VM with a signed-in test user. Take a snapshot before changing settings. Never set `APPLECRAFT_VM` on a personal Mac.

## Automated checks

Run `swift test` with the flag unset. Then run the following from the repository root inside the VM.

```sh
bash packaging/package.sh
APPLECRAFT_VM=1 APPLECRAFT_PACKAGES="$PWD/dist" swift test -c release
```

The live suite exercises each preference and its original value, a temporary launch agent, a sample app and caches. It also checks the Homebrew catalog when Homebrew is installed. The updater test rejects a bad checksum and replaces a disposable copy using the local ZIP. It does not download a release.

## Manual checks

| Action | Expected result |
| :--- | :--- |
| Open the DMG and drag the app to Applications. Eject the image and launch the installed copy. | The window opens from Applications. Record any macOS warning. |
| Search for `ShowPathbar`, inspect the keys, toggle the switch and reopen AppleCraft. | History still has the original value. Undo restores it and removes the entry. |
| Select two apps across categories and choose Clear. | The selection disappears without starting an install. |
| Open Uninstall for a test app and press Escape. | The app and its files stay in place. |
| In Cleanup, select one test cache and leave another unchecked. | Only the selected cache moves to the Trash. |
| Change a switch and choose Remove and quit. | The app closes, the setting stays changed and the saved originals are gone. Revert the VM snapshot. |

Check light and dark appearance, keyboard navigation and VoiceOver separately. Record the OS build and commit for each run. A VM without a battery cannot verify charge limits.
