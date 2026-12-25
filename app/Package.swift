// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Baaz",
    platforms: [.macOS("26.0")],
    targets: [
        .executableTarget(name: "Baaz"),
        .testTarget(name: "BaazTests", dependencies: ["Baaz"]),
    ]
)
