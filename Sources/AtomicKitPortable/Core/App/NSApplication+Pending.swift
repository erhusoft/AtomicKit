import Foundation
#if canImport(AppKit)
import AppKit
#endif

// MARK: - NSApplication appearance, menu, and termination

extension NSApplication {
    /// Reply returned by `applicationShouldTerminate(_:)` (`AppKit.NSApplication.TerminateReply`).
    public enum TerminateReply: Int, Sendable {
        case terminateNow = 0
        case terminateCancel = 1
        case terminateLater = 2
    }

    /// Whether the app is hidden (`AppKit.NSApplication.isHidden`). An app of Windows is never hidden whole: its windows
    /// are minimized one by one.
    public var isHidden: Bool { false }

    /// The main document window used for application actions.
    public var mainWindow: NSWindow? {
        get { pendingMainWindow }
        set { pendingMainWindow = newValue }
    }

    /// The application's main menu bar (`AppKit.NSApplication.mainMenu`).
    public var mainMenu: NSMenu? {
        get { pendingMainMenu }
        set { pendingMainMenu = newValue }
    }

    /// The effective appearance currently in use by the application (`AppKit.NSApplication.effectiveAppearance`).
    public var effectiveAppearance: NSAppearance {
        if let pendingAppearance { return pendingAppearance }
        #if canImport(AppKit)
        let isDark = AppKit.NSApp?.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return NSAppearance(named: isDark ? .darkAqua : .aqua)!
        #else
        return NSAppearance(named: (NSApplication.platform?.systemIsDark ?? false) ? .darkAqua : .aqua)!
        #endif
    }

    /// The appearance explicitly requested for the application (`AppKit.NSApplication.appearance`).
    public var appearance: NSAppearance? {
        get { pendingAppearance }
        set {
            pendingAppearance = newValue
            #if canImport(AppKit)
            AppKit.NSApp?.appearance = newValue?.nativeAppearance
            #elseif os(Windows)
            for window in windows { window.applicationAppearanceDidChange() }
            #endif
        }
    }

    /// Terminates the application cleanly (`AppKit.NSApplication.terminate(_:)`).
    public func terminate(_ sender: Any?) {
        #if canImport(AppKit)
        if let nativeApp = AppKit.NSApp {
            nativeApp.terminate(sender)
            return
        }
        #endif
        stop(sender)
    }
}
