#if !canImport(AppKit)
import Foundation

extension NSWindow {
    /// Posted when a window is about to close.
    public static let willCloseNotification = Notification.Name("NSWindowWillCloseNotification")
    /// Posted when a window is minimized.
    public static let didMiniaturizeNotification = Notification.Name("NSWindowDidMiniaturizeNotification")
    /// Posted when a window comes back from being minimized.
    public static let didDeminiaturizeNotification = Notification.Name("NSWindowDidDeminiaturizeNotification")
    /// Posted when a window is shown or hidden. Not one of AppKit: AtomicKit posts it on Windows.
    public static let didChangeVisibilityNotification = Notification.Name("NSWindowDidChangeVisibilityNotification")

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
