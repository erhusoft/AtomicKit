import Foundation
import AtomicGraphics
#if canImport(AppKit)
import AppKit
#endif

// MARK: - Application & Win32 Message Loop

/// Application delegate protocol (`AppKit.NSApplicationDelegate`).
@MainActor public protocol NSApplicationDelegate: AnyObject {
    func applicationDidFinishLaunching(_ notification: Any)

    /// Whether the process ends when the last window of the app closes (`AppKit`'s
    /// `applicationShouldTerminateAfterLastWindowClosed`), which is so unless the delegate says otherwise.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool
}

@MainActor extension NSApplicationDelegate {
    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        sender.usedDefaultTerminationDecision = true
        return true
    }
}

/// The singleton application manager, running the Win32 message loop on Windows (`AppKit.NSApplication`).
@MainActor @preconcurrency
public final class NSApplication {
    public struct ModalResponse: RawRepresentable, Equatable, Hashable, Sendable {
        public let rawValue: Int

        public init(rawValue: Int) {
            self.rawValue = rawValue
        }

        public static let OK = ModalResponse(rawValue: 1)
        public static let cancel = ModalResponse(rawValue: 0)
        /// The response associated with the first button added to an alert
        /// (`AppKit.NSApplication.ModalResponse.alertFirstButtonReturn`).
        public static let alertFirstButtonReturn = ModalResponse(rawValue: 1000)
        /// The response associated with the second button added to an alert
        /// (`AppKit.NSApplication.ModalResponse.alertSecondButtonReturn`).
        public static let alertSecondButtonReturn = ModalResponse(rawValue: 1001)
        /// The response associated with the third button added to an alert
        /// (`AppKit.NSApplication.ModalResponse.alertThirdButtonReturn`).
        public static let alertThirdButtonReturn = ModalResponse(rawValue: 1002)
    }

    public enum ActivationPolicy: Int, Sendable, Equatable {
        case regular = 0
        case accessory = 1
        case prohibited = 2
    }

    public static let shared = NSApplication()
    public static let willTerminateNotification = Notification.Name("NSApplicationWillTerminateNotification")
    public weak var delegate: (any NSApplicationDelegate)?
    // Pending AppKit members: storage so that what an app writes can be read back.
    weak var pendingMainWindow: NSWindow?
    #if !canImport(AppKit)
    let actionDispatcher = ActionDispatcher()
    #endif
    var pendingMainMenu: NSMenu?
    var pendingAppearance: NSAppearance?
    public private(set) var isRunning: Bool = false
    public private(set) var activationPolicy: ActivationPolicy = .regular
    public package(set) var windows: [NSWindow] = []
    public internal(set) var keyWindow: NSWindow?
    /// The event that is being dispatched (`AppKit.NSApplication.currentEvent`).
    public internal(set) var currentEvent: NSEvent?
    /// The picture of the app that its dialogs show (`AppKit.NSApplication.applicationIconImage`). The icon of the
    /// executable of Windows is not read yet: there is none until the app gives one.
    public var applicationIconImage: NSImage?
    /// Whether the app is the one in front (`AppKit.NSApplication.isActive`).
    public package(set) var isActive: Bool = true
    /// The types the app gives to the services of other apps and takes from them. Windows has no Services menu, so
    /// they are only kept.
    public private(set) var servicesMenuTypes: (send: [NSPasteboard.PasteboardType], return: [NSPasteboard.PasteboardType]) = ([], [])
    fileprivate var usedDefaultTerminationDecision = false

    /// Says what types the app gives to the services and takes from them
    /// (`AppKit.NSApplication.registerServicesMenuSendTypes(_:returnTypes:)`).
    public func registerServicesMenuSendTypes(_ sendTypes: [NSPasteboard.PasteboardType],
                                              returnTypes: [NSPasteboard.PasteboardType]) {
        servicesMenuTypes = (sendTypes, returnTypes)
    }

    /// Uses the delegate's answer when supplied, and the scene's policy otherwise.
    public func shouldTerminateAfterLastWindowClosed(
        delegate: (any NSApplicationDelegate)?, fallback: Bool
    ) -> Bool {
        let previous = usedDefaultTerminationDecision
        usedDefaultTerminationDecision = false
        defer { usedDefaultTerminationDecision = previous }
        let answer = delegate?.applicationShouldTerminateAfterLastWindowClosed(self)
        return usedDefaultTerminationDecision ? fallback : answer ?? fallback
    }

    private init() {}

    @discardableResult
    public func setActivationPolicy(_ policy: ActivationPolicy) -> Bool {
        self.activationPolicy = policy
        #if canImport(AppKit)
        let nativePolicy: AppKit.NSApplication.ActivationPolicy
        switch policy {
        case .regular: nativePolicy = .regular
        case .accessory: nativePolicy = .accessory
        case .prohibited: nativePolicy = .prohibited
        }
        return AppKit.NSApplication.shared.setActivationPolicy(nativePolicy)
        #else
        return true
        #endif
    }

    public func activate(ignoringOtherApps flag: Bool) {
        #if canImport(AppKit)
        AppKit.NSApplication.shared.activate(ignoringOtherApps: flag)
        #endif
    }

    /// Closes the active window (AtomicKit or native AppKit fallback on macOS).
    public func closeActiveWindow() {
        if let window = keyWindow ?? windows.first {
            window.close()
            return
        }
        #if canImport(AppKit)
        (AppKit.NSApplication.shared.keyWindow ?? AppKit.NSApplication.shared.windows.first)?.close()
        #endif
    }

    /// Miniaturizes the active window (AtomicKit or native AppKit fallback on macOS).
    public func miniaturizeActiveWindow() {
        if let window = keyWindow ?? windows.first {
            window.miniaturize(nil)
            return
        }
        #if canImport(AppKit)
        (AppKit.NSApplication.shared.keyWindow ?? AppKit.NSApplication.shared.windows.first)?.miniaturize(nil)
        #endif
    }

    /// Zooms the active window (AtomicKit or native AppKit fallback on macOS).
    public func zoomActiveWindow() {
        if let window = keyWindow ?? windows.first {
            window.zoom(nil)
            return
        }
        #if canImport(AppKit)
        (AppKit.NSApplication.shared.keyWindow ?? AppKit.NSApplication.shared.windows.first)?.zoom(nil)
        #endif
    }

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
        #else
        guard let platform = NSApplication.platform else {
            AtomicKitPending.note("NSApplication.run without a backend")
            return
        }
        platform.runEventLoop(while: { [unowned self] in self.isRunning })
        if isRunning {
            isRunning = false
            NotificationCenter.default.post(name: NSApplication.willTerminateNotification, object: self)
            exit(0)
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
        #else
        NSApplication.platform?.stopEventLoop()
        #endif
    }
}

@MainActor @preconcurrency
public let NSApp = NSApplication.shared

