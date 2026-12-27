#if !canImport(AppKit)
import Foundation

extension NSMenu {
    /// The delegate receiving menu updates.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    public var delegate: (any NSMenuDelegate)? {
        get {
            AtomicKitPending.note("NSMenu.delegate")
            return pendingDelegate
        }
        set {
            AtomicKitPending.note("NSMenu.delegate")
            pendingDelegate = newValue
        }
    }

    /// The notification name for a menu item sending its action.
    ///
    /// - Note: Pending in AtomicKit: Posting it requires a Swift action dispatch mechanism.
    public static let didSendActionNotification = Notification.Name("NSMenuDidSendActionNotification")
}
#endif
