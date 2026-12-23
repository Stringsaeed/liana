// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LianaKit",
    platforms: [.macOS(.v14)],
    products: [.library(name: "LianaKit", targets: ["LianaKit"])],
    targets: [
        .target(name: "LianaKit"),
        .testTarget(name: "LianaKitTests", dependencies: ["LianaKit"]),
    ]
)
