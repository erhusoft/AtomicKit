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

    /// The named action associated with the item.
    ///
    /// - Note: Pending in AtomicKit: Stores a selector alongside the closure-based action. Invoking it requires a Swift action dispatch mechanism.
    public var selectorAction: Selector? {
        get {
            AtomicKitPending.note("NSMenuItem.selectorAction")
            return pendingSelectorAction
        }
        set {
            AtomicKitPending.note("NSMenuItem.selectorAction")
            pendingSelectorAction = newValue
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
#endif
