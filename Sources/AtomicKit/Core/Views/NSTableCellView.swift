#if !canImport(AppKit)
import Foundation

/// A view used to present a cell in a table.
///
/// - Note: Pending in AtomicKit: Stores its text field outlet.
open class NSTableCellView: NSView {
    private weak var pendingTextField: NSTextField?

    /// The text field displaying the cell label.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var textField: NSTextField? {
        get {
            AtomicKitPending.note("NSTableCellView.textField")
            return pendingTextField
        }
        set {
            AtomicKitPending.note("NSTableCellView.textField")
            pendingTextField = newValue
        }
    }

    /// Creates the view at the given frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes an empty view configuration.
    public override init(frame frameRect: NSRect) {
        AtomicKitPending.note("NSTableCellView.init(frame:)")
        super.init(frame: frameRect)
    }

    /// Creates a view with a zero frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes an empty view configuration.
    public convenience init() {
        AtomicKitPending.note("NSTableCellView.init()")
        self.init(frame: .zero)
    }
}
#endif
