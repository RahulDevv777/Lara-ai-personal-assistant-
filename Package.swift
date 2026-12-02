// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Lara",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "LaraCore", targets: ["LaraCore"]),
        .executable(name: "lara-cli", targets: ["LaraCLI"]),
    ],
    targets: [
        .target(name: "LaraCore"),
        .executableTarget(name: "LaraCLI", dependencies: ["LaraCore"]),
        .testTarget(name: "LaraCoreTests", dependencies: ["LaraCore"]),
    ]
)
