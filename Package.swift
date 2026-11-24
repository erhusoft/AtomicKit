// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WinAppKit",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "WinAppKit", targets: ["WinAppKit"]),
    ],
    dependencies: [
        .package(path: "../CoreGraphics"),
        .package(path: "../CoreText"),
    ],
    targets: [
        .target(
            name: "WinAppKit",
            dependencies: [
                .product(name: "WinCoreGraphics", package: "CoreGraphics"),
                .product(name: "WinCoreText", package: "CoreText"),
            ]
        ),
        .testTarget(
            name: "WinAppKitTests",
            dependencies: ["WinAppKit"]
        ),
    ]
)
