<!-- Made by Nordan -->
<p align="center">
  <img src="assets/panther.png" alt="AppleCraft logo" width="128">
</p>

<h1 align="center">AppleCraft</h1>

<p align="center">
  Set up macOS, install apps and change hidden system settings.
</p>

AppleCraft is a Mac app written in Rust with Iced. It is in early development: the window opens, and nothing else is built yet. There is no download.

It targets Apple Silicon Macs with macOS 15 or later.

## Build

You need a Mac with the Xcode command line tools and [rustup](https://rustup.rs). `rust-toolchain.toml` picks the Rust version.

```sh
cargo run
./packaging/bundle.sh
```

The script builds `dist/AppleCraft.app` with an ad-hoc signature. [CONTRIBUTING.md](CONTRIBUTING.md) has the checks for pull requests.

## License

[MIT](LICENSE)
