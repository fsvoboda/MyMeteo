// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MeteoCore",
    platforms: [.iOS("26.0"), .macOS("26.0")],
    products: [.library(name: "MeteoCore", targets: ["MeteoCore"])],
    targets: [
        .target(name: "MeteoCore"),
        .testTarget(name: "MeteoCoreTests", dependencies: ["MeteoCore"]),
    ]
)
