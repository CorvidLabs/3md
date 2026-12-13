// swift-tools-version: 6.0
// Public-evidence measurement for REQ-ThreeMD-048 (Swift). Stock release
// profile: portable numbers, not machine-tuned ones.
import PackageDescription

let package = Package(
    name: "agent-bench-swift",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(path: "../../../.."),
    ],
    targets: [
        .executableTarget(
            name: "agent-bench-swift",
            dependencies: [.product(name: "ThreeMD", package: "3md")]
        ),
    ]
)
