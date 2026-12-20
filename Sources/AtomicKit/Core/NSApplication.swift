import Foundation
import AtomicGraphics
#if canImport(WinSDK)
import WinSDK
#endif

// MARK: - Application & Win32 Message Loop

/// Application delegate protocol (`AppKit.NSApplicationDelegate`).
public protocol NSApplicationDelegate: AnyObject {
    func applicationDidFinishLaunching(_ notification: Any)
}

/// The singleton application manager, running the Win32 message loop on Windows (`AppKit.NSApplication`).
@MainActor
public final class NSApplication {
    public struct ModalResponse: RawRepresentable, Equatable, Hashable, Sendable {
        public let rawValue: Int

        public init(rawValue: Int) {
            self.rawValue = rawValue
        }

        public static let OK = ModalResponse(rawValue: 1)
        public static let cancel = ModalResponse(rawValue: 0)
    }

    public static let shared = NSApplication()
    public weak var delegate: (any NSApplicationDelegate)?
    public private(set) var isRunning: Bool = false
    public internal(set) var windows: [NSWindow] = []
    public internal(set) var keyWindow: NSWindow?

    private init() {}

    public func run() {
        self.isRunning = true
        delegate?.applicationDidFinishLaunching(())

        #if canImport(Darwin)
        // Correr el event loop nativo de macOS vía runtime de ObjC
        if let nsAppClass = objc_getClass("NSApplication") as? AnyClass {
            let selShared = sel_registerName("sharedApplication")
            let selRun = sel_registerName("run")
            typealias SharedFn = @convention(c) (AnyClass, Selector) -> AnyObject
            typealias RunFn = @convention(c) (AnyObject, Selector) -> Void

            let sharedImpl = unsafeBitCast(class_getMethodImplementation(object_getClass(nsAppClass), selShared), to: SharedFn.self)
            let rawApp = sharedImpl(nsAppClass, selShared)

            let runImpl = unsafeBitCast(class_getMethodImplementation(nsAppClass, selRun), to: RunFn.self)
            runImpl(rawApp, selRun)
        }
        #elseif canImport(WinSDK)
        var msg = MSG()
        while isRunning && GetMessageW(&msg, nil, 0, 0) {
            TranslateMessage(&msg)
            DispatchMessageW(&msg)
        }
        #endif
    }

    public func stop(_ sender: Any? = nil) {
        self.isRunning = false
        #if canImport(Darwin)
        if let nsAppClass = objc_getClass("NSApplication") as? AnyClass {
            let selShared = sel_registerName("sharedApplication")
            let selStop = sel_registerName("stop:")
            typealias SharedFn = @convention(c) (AnyClass, Selector) -> AnyObject
            typealias StopFn = @convention(c) (AnyObject, Selector, AnyObject?) -> Void

            let sharedImpl = unsafeBitCast(class_getMethodImplementation(object_getClass(nsAppClass), selShared), to: SharedFn.self)
            let rawApp = sharedImpl(nsAppClass, selShared)

            let stopImpl = unsafeBitCast(class_getMethodImplementation(nsAppClass, selStop), to: StopFn.self)
            stopImpl(rawApp, selStop, nil)
        }
        #elseif canImport(WinSDK)
        PostQuitMessage(0)
        #endif
    }
}

@MainActor
public let NSApp = NSApplication.shared

