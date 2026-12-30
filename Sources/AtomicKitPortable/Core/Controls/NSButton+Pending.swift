#if !canImport(AppKit)
import Foundation

extension NSButton {
    /// Marks a button as performing a destructive operation.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    public var hasDestructiveAction: Bool {
        get {
            AtomicKitPending.note("NSButton.hasDestructiveAction")
            return pendingHasDestructiveAction
        }
        set {
            AtomicKitPending.note("NSButton.hasDestructiveAction")
            pendingHasDestructiveAction = newValue
        }
    }
}
#endif
