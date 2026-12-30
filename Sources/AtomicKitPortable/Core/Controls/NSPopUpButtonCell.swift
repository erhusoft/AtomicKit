#if !canImport(AppKit)
import Foundation

/// The legacy cell that configures a pop-up button.
///
/// - Note: Pending in AtomicKit: Stores arrow placement.
open class NSPopUpButtonCell: NSMenuItemCell, NSMenuItemValidation {
    private var pendingArrowPosition: NSPopUpButton.ArrowPosition = .arrowAtCenter

    /// The placement of the arrow indicator.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var arrowPosition: NSPopUpButton.ArrowPosition {
        get {
            AtomicKitPending.note("NSPopUpButtonCell.arrowPosition")
            return pendingArrowPosition
        }
        set {
            AtomicKitPending.note("NSPopUpButtonCell.arrowPosition")
            pendingArrowPosition = newValue
        }
    }

    /// Creates a pop-up button cell.
    ///
    /// - Note: Pending in AtomicKit: Initializes a cell configuration.
    public init(textCell stringValue: String, pullsDown pullDown: Bool) {
        AtomicKitPending.note("NSPopUpButtonCell.init(textCell:pullsDown:)")
        super.init()
    }

    /// Checks whether a pop-up menu item can be selected.
    ///
    /// - Note: Pending in AtomicKit: Returns false. Validating named actions requires Swift action dispatch.
    open func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        AtomicKitPending.note("NSPopUpButtonCell.validateMenuItem(_:)")
        return false
    }
}
#endif
