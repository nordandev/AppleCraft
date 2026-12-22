<!-- Made by Nordan -->
# Contributing to AppleCraft

Send changes as GitHub pull requests, one change per pull request. Run `swift test` first.

`Sources/AppleCraftCore` reads and changes the Mac and has no interface. `Sources/AppleCraft` is the window.

## Tests

`swift test` never changes the Mac it runs on. The tests in `LiveTests` change settings, load a launch agent and move files to the Trash. They run only with `APPLECRAFT_VM=1`. Set it in a macOS virtual machine and nowhere else.

```sh
APPLECRAFT_VM=1 swift test
```

Any file, preference or launch agent that AppleCraft creates must also go away with "Remove and quit" in Settings.
