#if !canImport(AppKit)
import Foundation

/// Receives menu update and highlight callbacks.
///
/// - Note: Pending in AtomicKit: Defines Swift callbacks. The pending delegate is not invoked automatically.
@MainActor
public protocol NSMenuDelegate: AnyObject {
    /// Asks the delegate to refresh the menu items.
    ///
    /// - Note: Pending in AtomicKit: Menu delegates can implement this callback.
    func menuNeedsUpdate(_ menu: NSMenu)

    /// Notifies the delegate before an item is highlighted.
    ///
    /// - Note: Pending in AtomicKit: Menu delegates can implement this callback.
    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?)
}

extension NSMenuDelegate {
    /// Asks the delegate to refresh the menu items.
    ///
    /// - Note: Pending in AtomicKit: Provides the default for an optional callback.
    public func menuNeedsUpdate(_ menu: NSMenu) {
        AtomicKitPending.note("NSMenuDelegate.menuNeedsUpdate(_:)")
    }

    /// Notifies the delegate before an item is highlighted.
    ///
    /// - Note: Pending in AtomicKit: Provides the default for an optional callback.
    public func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
        AtomicKitPending.note("NSMenuDelegate.menu(_:willHighlight:)")
    }
}
#endif
