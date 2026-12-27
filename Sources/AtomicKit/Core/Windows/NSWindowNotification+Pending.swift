#if !canImport(AppKit)
import Foundation

extension NSWindow {
    /// Identifies notifications that a window has stopped being the key window.
    ///
    /// - Note: Pending in AtomicKit: Defines the notification name. AtomicKit does not post it yet.
    public static let didResignKeyNotification = Notification.Name("NSWindowDidResignKeyNotification")
}
#endif
