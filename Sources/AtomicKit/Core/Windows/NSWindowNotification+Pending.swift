#if !canImport(AppKit)
import Foundation

extension NSWindow {
    /// Posted when a window becomes the key window.
    public static let didBecomeKeyNotification = Notification.Name("NSWindowDidBecomeKeyNotification")

    /// Posted when a window stops being the key window.
    public static let didResignKeyNotification = Notification.Name("NSWindowDidResignKeyNotification")

    /// Posted when a window's frame size changes.
    public static let didResizeNotification = Notification.Name("NSWindowDidResizeNotification")

    /// Posted when a window moves on screen.
    public static let didMoveNotification = Notification.Name("NSWindowDidMoveNotification")
}
#endif
