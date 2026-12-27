#if !canImport(AppKit)
import Foundation

extension NSMenuItem {
    /// The target of the selector action.
    ///
    /// - Note: Pending in AtomicKit: Stores a weak reference. Invoking actions requires a Swift action dispatch mechanism.
    public var target: AnyObject? {
        get {
            AtomicKitPending.note("NSMenuItem.target")
            return pendingTarget
        }
        set {
            AtomicKitPending.note("NSMenuItem.target")
            pendingTarget = newValue
        }
    }

    /// Creates an empty menu item.
    ///
    /// - Note: Pending in AtomicKit: Initializes an item configuration.
    public convenience init() {
        AtomicKitPending.note("NSMenuItem.init()")
        self.init(title: "")
    }
}

/// Provides an AppKit selector action without replacing the existing closure action.
///
/// - Note: Pending in AtomicKit: Invoking selectors requires a Swift action dispatch mechanism.
public protocol NSMenuItemSelectorAction: AnyObject {}

extension NSMenuItem: NSMenuItemSelectorAction {}

extension NSMenuItemSelectorAction where Self: NSMenuItem {
    /// The selector associated with the menu item.
    ///
    /// - Note: Pending in AtomicKit: Stores the selector. Invoking it requires
    ///   a Swift action dispatch mechanism.
    public var action: Selector? {
        get {
            AtomicKitPending.note("NSMenuItem.action")
            return pendingSelectorAction
        }
        set {
            AtomicKitPending.note("NSMenuItem.action")
            pendingSelectorAction = newValue
        }
    }
}
#endif
