#if !canImport(AppKit)
import Foundation

/// Receives menu update and highlight callbacks.
@MainActor
public protocol NSMenuDelegate: AnyObject {
    /// Asks the delegate to refresh the menu items.
    func menuNeedsUpdate(_ menu: NSMenu)

    /// Notifies the delegate before an item is highlighted.
    ///
    /// - Note: Pending in AtomicKit: The native menu backend is responsible for highlight notifications.
    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?)

    /// The menu is about to be shown (`AppKit.NSMenuDelegate.menuWillOpen(_:)`).
    func menuWillOpen(_ menu: NSMenu)

    /// The menu was closed (`AppKit.NSMenuDelegate.menuDidClose(_:)`).
    func menuDidClose(_ menu: NSMenu)
}

extension NSMenuDelegate {
    /// Asks the delegate to refresh the menu items.
    public func menuNeedsUpdate(_ menu: NSMenu) {}

    /// Notifies the delegate before an item is highlighted.
    public func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {}

    /// The menu is about to be shown.
    public func menuWillOpen(_ menu: NSMenu) {}

    /// The menu was closed.
    public func menuDidClose(_ menu: NSMenu) {}
}
#endif
