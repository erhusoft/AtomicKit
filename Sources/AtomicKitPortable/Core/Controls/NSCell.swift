#if !canImport(AppKit)
import Foundation

/// The legacy representation of a control cell.
///
/// - Note: Pending in AtomicKit: Provides the type used by the outline tooltip callback.
@MainActor
open class NSCell: NSObject {
}

/// A cell that can be associated with an action.
///
/// - Note: Pending in AtomicKit: Provides an inheritance link for pop-up cells.
open class NSActionCell: NSCell {
}

/// The legacy cell representation of a button.
///
/// - Note: Pending in AtomicKit: Provides an inheritance link for pop-up cells.
open class NSButtonCell: NSActionCell {
}

/// The cell representation of a menu item.
///
/// - Note: Pending in AtomicKit: Provides an inheritance link for pop-up cells.
open class NSMenuItemCell: NSButtonCell {
}
#endif
