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
            .linkedLibrary("dxgi"),
        ]
    ),
    // Lo que el sistema hace en Windows para las clases portables: diálogos, ventanas, menús, el bucle de eventos.
    .target(
        name: "AtomicKitWin32",
        dependencies: [
            "AtomicKitPortable", "CAtomicKitWin",
            .product(name: "AtomicGraphics", package: "AtomicGraphics"),
            .product(name: "AtomicText", package: "AtomicText"),
        ],
        path: "Sources/AtomicKitWin32",
        // timeBeginPeriod, for the event loop.
        linkerSettings: [.linkedLibrary("winmm")]
    ),
]
let windowsBackend: [Target.Dependency] = ["AtomicKitWin32"]
let windowsProducts: [Product] = [.library(name: "CAtomicKitWin", targets: ["CAtomicKitWin"])]
#else
let windowsTargets: [Target] = []
let windowsBackend: [Target.Dependency] = []
let windowsProducts: [Product] = []
#endif

let package = Package(
    name: "AtomicKit",
    platforms: [.macOS(.v15)],
    products: [
        // AtomicKitPortable va en el producto, aunque nadie fuera lo importe: quien depende de AtomicKit queda así
        // dependiendo también de él, y su compilación incremental se rehace cuando cambia una clase de Portable. Con solo
        // la fachada, que no cambia, los archivos que la importan no se recompilan y se quedan con la disposición vieja
        // de las clases (campos y tabla de métodos), y el binario revienta.
        .library(name: "AtomicKit", targets: ["AtomicKit", "AtomicKitPortable"]),
        // UniformTypeIdentifiers en macOS; en Windows, que no lo tiene, `UTType` propio con la misma API.
        .library(name: "AtomicUniformTypeIdentifiers", targets: ["AtomicUniformTypeIdentifiers"]),
        // CoreTransferable en macOS; en Windows, `Transferable` propio con la misma API.
        .library(name: "AtomicCoreTransferable", targets: ["AtomicCoreTransferable"]),
    ] + windowsProducts,
    dependencies: [
        .package(path: "../AtomicGraphics"),
        .package(path: "../AtomicText"),
        // Solo por AtomicCombine, que da `TopLevelEncoder` a `CodableRepresentation` en Windows.
        .package(path: "../AtomicCore"),
    ],
    targets: windowsTargets + [
        .target(name: "AtomicUniformTypeIdentifiers"),
        .target(
            name: "AtomicCoreTransferable",
            dependencies: [
                "AtomicUniformTypeIdentifiers",
                .product(name: "AtomicCombine", package: "AtomicCore"),
            ]
        ),
        // Las clases NS* propias, sin nada del sistema: lo de Windows está en AtomicKitWin32, que se pone solo al
        // cargar el programa. En macOS se reexporta de forma provisional hasta que AtomicKit sea AppKit (K6).
        .target(
            name: "AtomicKitPortable",
            dependencies: [
                "AtomicUniformTypeIdentifiers",
                .product(name: "AtomicGraphics", package: "AtomicGraphics"),
                .product(name: "AtomicText", package: "AtomicText"),
                // CoreText's API: on the Mac CoreText itself, on Windows made over DirectWrite. NSFont is a CTFont.
                .product(name: "AtomicCoreText", package: "AtomicText"),
            ],
            path: "Sources/AtomicKitPortable",
            swiftSettings: [
                .define("STANDALONE")
            ]
        ),
        // Lo que usan AtomicCore y AtomicUI: el único sitio que decide qué se reexporta en cada sistema.
        .target(
            name: "AtomicKit",
            dependencies: ["AtomicKitPortable"] + windowsBackend,
            path: "Sources/AtomicKitFacade"
        ),
        .testTarget(
            name: "AtomicKitNativeMacTests",
            dependencies: ["AtomicKit", "AtomicKitPortable"],
            path: "Tests/AtomicKitNativeMacTests"
        ),
        .testTarget(
            name: "AtomicKitTests",
            dependencies: ["AtomicKit", "AtomicKitPortable", "AtomicUniformTypeIdentifiers", "AtomicCoreTransferable"],
            swiftSettings: [
                .define("STANDALONE")
            ]
        ),
    ]
)
