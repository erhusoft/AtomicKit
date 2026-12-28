#if !canImport(AppKit)
import Foundation

extension NSMenu {
    /// The delegate receiving menu updates.
    public var delegate: (any NSMenuDelegate)? {
        get { menuDelegate }
        set { menuDelegate = newValue }
    }

    /// Posted before invoking a selected menu item's action.
    public static let willSendActionNotification = Notification.Name("NSMenuWillSendActionNotification")

    /// Posted after invoking a selected menu item's action.
    public static let didSendActionNotification = Notification.Name("NSMenuDidSendActionNotification")
}
#endif
