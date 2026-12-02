// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Lara",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "LaraCore", targets: ["LaraCore"]),
        .executable(name: "lara-cli", targets: ["LaraCLI"]),
        .executable(name: "Lara", targets: ["Lara"]),
    ],
    dependencies: [
        .package(url: "https://github.com/argmaxinc/argmax-oss-swift", from: "1.1.0"),
        .package(url: "https://github.com/FluidInference/FluidAudio", from: "0.7.0"),
    ],
    targets: [
        .target(name: "LaraCore"),
        .target(name: "LaraMac", dependencies: [
            "LaraCore",
            .product(name: "WhisperKit", package: "argmax-oss-swift"),
            .product(name: "FluidAudio", package: "FluidAudio"),
        ]),
        .executableTarget(name: "LaraCLI", dependencies: ["LaraCore", "LaraMac"]),
        .executableTarget(name: "Lara", dependencies: ["LaraMac"]),
        .testTarget(name: "LaraCoreTests", dependencies: ["LaraCore"]),
        .testTarget(name: "LaraMacTests", dependencies: ["LaraMac"]),
    ]
)
