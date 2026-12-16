// swift-tools-version:6.2
import PackageDescription

let package = Package(
    name: "Keycap",
    platforms: [.macOS(.v26)],
    targets: [
        .executableTarget(
            name: "Keycap",
            path: "Sources/Keycap"
        ),
        .testTarget(
            name: "KeycapTests",
            dependencies: ["Keycap"],
            path: "Tests/KeycapTests"
        ),
    ]
)
