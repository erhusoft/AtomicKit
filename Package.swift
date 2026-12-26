// swift-tools-version: 6.0
import PackageDescription

// El COM de OLE Drag & Drop y UI Automation solo existe en Windows.
#if os(Windows)
let windowsTargets: [Target] = [
    .target(
        name: "CAtomicKitWin",
        path: "Sources/CAtomicKitWin",
        publicHeadersPath: "include",
        cxxSettings: [.unsafeFlags(["-O2", "-std=c++17"])],
        linkerSettings: [
            .linkedLibrary("ole32"),
            .linkedLibrary("uiautomationcore"),
            .linkedLibrary("user32"),
            .linkedLibrary("gdi32"),
        ]
    ),
]
let windowsDependencies: [Target.Dependency] = ["CAtomicKitWin"]
let windowsProducts: [Product] = [.library(name: "CAtomicKitWin", targets: ["CAtomicKitWin"])]
#else
let windowsTargets: [Target] = []
let windowsDependencies: [Target.Dependency] = []
let windowsProducts: [Product] = []
#endif

let package = Package(
    name: "AtomicKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "AtomicKit", targets: ["AtomicKit"]),
    ] + windowsProducts,
    dependencies: [
        .package(path: "../AtomicGraphics"),
        .package(path: "../AtomicText"),
    ],
    targets: windowsTargets + [
        .target(
            name: "AtomicKit",
            dependencies: [
                .product(name: "AtomicGraphics", package: "AtomicGraphics"),
                .product(name: "AtomicText", package: "AtomicText"),
            ] + windowsDependencies,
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
