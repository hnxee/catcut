// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CatCutCore",
    platforms: [.macOS("26.0")],
    products: [
        .library(name: "CatCutCore", targets: ["CatCutCore"]),
    ],
    targets: [
        .target(name: "CatCutCore"),
        .testTarget(name: "CatCutCoreTests", dependencies: ["CatCutCore"]),
    ]
)
