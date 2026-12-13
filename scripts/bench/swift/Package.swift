// Local performance harness for the Swift ThreeMD library, mirroring the
// operations and method of docs/design/threemd-2.1/perf-gate.md and the Rust
// harness at scripts/bench/rust-bench. Not published.
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "swift-bench",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(path: "../../.."),
    ],
    targets: [
        .executableTarget(
            name: "swift-bench",
            dependencies: [.product(name: "ThreeMD", package: "3md")],
            path: "Sources/swift-bench"
        ),
    ]
)
