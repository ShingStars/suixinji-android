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
    dependencies: [
        .package(url: "https://github.com/weichsel/ZIPFoundation.git", from: "0.9.19")
    ],
    targets: [
        .target(
            name: "SuixinjiCore",
            dependencies: [
                .product(name: "ZIPFoundation", package: "ZIPFoundation")
            ],
            path: "Sources/SuixinjiCore"
        ),
        .testTarget(
            name: "SuixinjiCoreTests",
            dependencies: ["SuixinjiCore"],
            path: "Tests/SuixinjiCoreTests"
        )
    ]
)
