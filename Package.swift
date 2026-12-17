// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AtomicKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "AtomicKit", targets: ["AtomicKit"]),
    ],
    dependencies: [
        .package(path: "../AtomicGraphics"),
        .package(path: "../AtomicText"),
    ],
    targets: [
        .target(
            name: "AtomicKit",
            dependencies: [
                .product(name: "AtomicGraphics", package: "AtomicGraphics"),
                .product(name: "AtomicText", package: "AtomicText"),
            ],
            swiftSettings: [
                .define("STANDALONE")
            ]
        ),
        .testTarget(
            name: "AtomicKitNativeMacTests",
            dependencies: ["AtomicKit"],
            path: "Tests/AtomicKitNativeMacTests"
        ),
        .testTarget(
            name: "AtomicKitTests",
            dependencies: ["AtomicKit"],
            swiftSettings: [
                .define("STANDALONE")
            ]
        ),
    ]
)
