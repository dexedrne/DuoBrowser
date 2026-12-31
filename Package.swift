// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DuoCoverKit",
    platforms: [.iOS(.v18), .macOS(.v14)],
    products: [.library(name: "DuoCoverKit", targets: ["DuoCoverKit"])],
    targets: [
        .target(name: "DuoCoverKit"),
        .testTarget(name: "DuoCoverKitTests", dependencies: ["DuoCoverKit"])
    ]
)
