// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AppKit",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "AppKit", targets: ["AppKit"]),
    ],
    dependencies: [
        .package(path: "../CoreGraphics"),
        .package(path: "../CoreText"),
    ],
    targets: [
        .target(
            name: "AppKit",
            dependencies: [
                .product(name: "CoreGraphics", package: "CoreGraphics"),
                .product(name: "CoreText", package: "CoreText"),
            ]
        ),
        .testTarget(
            name: "AppKitTests",
            dependencies: ["AppKit"]
        ),
    ]
)
