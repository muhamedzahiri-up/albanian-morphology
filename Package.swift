// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Trajta",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(name: "Trajta"),
        .testTarget(name: "TrajtaTests", dependencies: ["Trajta"], path: "tests/TrajtaTests")
    ]
)
