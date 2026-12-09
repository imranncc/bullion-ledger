// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "BullionLabApple",
    platforms: [.macOS(.v14), .iOS(.v17)],
    targets: [
        .target(name: "BullionCore"),
        .executableTarget(name: "ReviewApp", dependencies: ["BullionCore"]),
        .testTarget(name: "BullionCoreTests", dependencies: ["BullionCore"])
    ])
