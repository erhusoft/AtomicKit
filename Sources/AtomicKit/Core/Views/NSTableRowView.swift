#if !canImport(AppKit)
import Foundation

/// A view that hosts the cells of a table row.
///
/// - Note: Pending in AtomicKit: Stores its emphasis flag.
open class NSTableRowView: NSView {
    private var pendingIsEmphasized: Bool = false

    /// Whether the row should use emphasized selection styling.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var isEmphasized: Bool {
        get {
            AtomicKitPending.note("NSTableRowView.isEmphasized")
            return pendingIsEmphasized
        }
        set {
            AtomicKitPending.note("NSTableRowView.isEmphasized")
            pendingIsEmphasized = newValue
        }
    }

    /// Creates the view at the given frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes an empty view configuration.
    public override init(frame frameRect: NSRect) {
        AtomicKitPending.note("NSTableRowView.init(frame:)")
        super.init(frame: frameRect)
    }

    /// Creates a view with a zero frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes an empty view configuration.
    public convenience init() {
        AtomicKitPending.note("NSTableRowView.init()")
        self.init(frame: .zero)
    }
}
#endif
