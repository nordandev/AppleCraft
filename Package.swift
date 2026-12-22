// swift-tools-version: 6.2
// Made by Nordan
import PackageDescription

let package = Package(
    name: "AppleCraft",
    platforms: [.macOS(.v26)],
    targets: [
        // Everything that reads or changes the Mac, without any interface.
        .target(name: "AppleCraftCore"),
        .executableTarget(name: "AppleCraft", dependencies: ["AppleCraftCore"]),
        .testTarget(name: "AppleCraftCoreTests", dependencies: ["AppleCraftCore"]),
    ]
)
