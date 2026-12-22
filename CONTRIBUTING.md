<!-- Made by Nordan -->
# Contributing to AppleCraft

Send changes as GitHub pull requests, one change per pull request. Run these checks on a Mac first.

```sh
cargo clippy --all-targets --locked -- -D warnings
cargo test --locked
```

From Windows or Linux you can check the Mac code without building it, once rustup has the target from `rust-toolchain.toml`.

```sh
cargo clippy --all-targets --locked --target aarch64-apple-darwin -- -D warnings
```

`cargo run` also opens the window on Windows for layout work. AppleCraft ships for macOS only, so put code that reads or changes the system behind `#[cfg(target_os = "macos")]`.

Tests never change the Mac they run on. Check system changes by hand in a macOS virtual machine, and write in the pull request which macOS version you used.

Any file, preference or launch agent that AppleCraft creates must also be removed when it is uninstalled.
