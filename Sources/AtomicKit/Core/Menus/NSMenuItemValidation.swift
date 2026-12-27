#if !canImport(AppKit)
import Foundation

/// The contract for deciding whether a menu command is available.
///
/// - Note: Pending in AtomicKit: Using validation in menus requires a Swift
///   action dispatch mechanism that resolves the command's target.
@MainActor
public protocol NSMenuItemValidation: AnyObject {
    /// Checks whether the supplied item should be enabled.
    ///
    /// - Note: Pending in AtomicKit: Menus do not dispatch this callback yet.
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool
}
#endif
