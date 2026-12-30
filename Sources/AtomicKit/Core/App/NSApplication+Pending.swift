import Foundation
#if canImport(AppKit)
import AppKit
#elseif canImport(WinSDK)
import WinSDK
#endif

// MARK: - NSApplication appearance, menu, and termination

extension NSApplication {
    /// Reply returned by `applicationShouldTerminate(_:)` (`AppKit.NSApplication.TerminateReply`).
    public enum TerminateReply: Int, Sendable {
        case terminateNow = 0
        case terminateCancel = 1
        case terminateLater = 2
    }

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
        #elseif canImport(WinSDK)
        return NSAppearance(named: WindowsAppearance.isDark ? .darkAqua : .aqua)!
        #else
        return NSAppearance(named: .aqua)!
        #endif
    }

    /// The appearance explicitly requested for the application (`AppKit.NSApplication.appearance`).
    public var appearance: NSAppearance? {
        get { pendingAppearance }
        set {
            pendingAppearance = newValue
            #if canImport(AppKit)
            AppKit.NSApp?.appearance = newValue?.nativeAppearance
            #elseif canImport(WinSDK)
            for window in windows {
                if let hwnd = window.hwnd {
                    window.updateDwmDarkMode(hwnd)
                    window.contentView?.viewDidChangeEffectiveAppearance()
                    window.toolbarAppearanceDidChange()
                    InvalidateRect(hwnd, nil, false)
                }
            }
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
