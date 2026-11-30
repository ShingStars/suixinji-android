// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SuixinjiCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "SuixinjiCore", targets: ["SuixinjiCore"])
    ],
    targets: [
        .target(
            name: "SuixinjiCore",
            path: "Sources/SuixinjiCore"
        ),
        .testTarget(
            name: "SuixinjiCoreTests",
            dependencies: ["SuixinjiCore"],
            path: "Tests/SuixinjiCoreTests"
        )
    ]
)
