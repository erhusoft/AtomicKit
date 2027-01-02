#if !canImport(AppKit)
import Foundation

/// A button that presents a menu of choices.
///
/// - Note: Pending in AtomicKit: Stores its menu, arrow configuration and selected item. Menu presentation is pending.
open class NSPopUpButton: NSButton {
    /// The placement of the arrow on a pop-up button.
    public enum ArrowPosition: UInt, Sendable {
        /// Omits the arrow.
        case noArrow = 0
        /// Centers the arrow.
        case arrowAtCenter = 1
        /// Places the arrow at the bottom.
        case arrowAtBottom = 2
    }

    private var pendingSelectedItem: NSMenuItem?

    /// The items belonging to the button menu.
    ///
    /// - Note: Pending in AtomicKit: Reads the stored menu items.
    open var itemArray: [NSMenuItem] {
        AtomicKitPending.note("NSPopUpButton.itemArray")
        return menu?.items ?? []
    }

    /// Creates a menu button with the specified presentation mode.
    ///
    /// - Note: Pending in AtomicKit: Creates the button and its cell.
    public init(frame buttonFrame: NSRect, pullsDown flag: Bool) {
        AtomicKitPending.note("NSPopUpButton.init(frame:pullsDown:)")
        super.init(frame: buttonFrame)
        cell = NSPopUpButtonCell(textCell: "", pullsDown: flag)
    }

    /// Creates an empty pop-up button.
    ///
    /// - Note: Pending in AtomicKit: Creates an empty button and its cell.
    public convenience init() {
        AtomicKitPending.note("NSPopUpButton.init()")
        self.init(frame: .zero, pullsDown: false)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSPopUpButton.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    /// Selects a menu item.
    ///
    /// - Note: Pending in AtomicKit: Stores the selected item without updating a native menu.
    open func select(_ item: NSMenuItem?) {
        AtomicKitPending.note("NSPopUpButton.select(_:)")
        pendingSelectedItem = item
    }
}
#endif
