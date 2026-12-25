// swift-tools-version:5.9
// Package manifest for the Baaz Mac app: the executable target Baaz and its test target.
// The build script builds with swiftc alone; this is for SwiftPM.

import PackageDescription

let package = Package(
    name: "Baaz",
    platforms: [.macOS("26.0")],
    targets: [
        .executableTarget(name: "Baaz"),
        .testTarget(name: "BaazTests", dependencies: ["Baaz"]),
    ]
)
