// swift-tools-version: 6.0
// The phone engine for Lara: a separate program that holds the Linphone code (AGPL v3, see LICENSE).
// Lara itself never links to it; it starts this program and talks to it by lines of JSON.
// Build: ./fetch-sdk.sh once, then swift build -c release
import PackageDescription
let package = Package(
    name: "lara-phone-helper",
    platforms: [.macOS(.v14)],
    dependencies: [.package(path: "SDK/pkg")],
    targets: [.executableTarget(name: "lara-phone-helper", dependencies: [.product(name: "linphonesw", package: "pkg")],
                                swiftSettings: [.swiftLanguageMode(.v5)])]
)
