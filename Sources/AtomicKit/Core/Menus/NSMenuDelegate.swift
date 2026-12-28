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
}

extension NSMenuDelegate {
    /// Asks the delegate to refresh the menu items.
    public func menuNeedsUpdate(_ menu: NSMenu) {}

    /// Notifies the delegate before an item is highlighted.
    ///
    /// - Note: Pending in AtomicKit: Provides the default for an optional callback.
    public func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
        AtomicKitPending.note("NSMenuDelegate.menu(_:willHighlight:)")
    }
}
#endif
