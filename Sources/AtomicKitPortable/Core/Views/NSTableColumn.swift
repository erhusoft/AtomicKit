#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// Describes a column displayed by a table.
///
/// - Note: Pending in AtomicKit: Stores column metadata.
@MainActor
open class NSTableColumn: NSObject {
    private var pendingIdentifier: NSUserInterfaceItemIdentifier = NSUserInterfaceItemIdentifier("")

    /// The stable identifier of the column.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var identifier: NSUserInterfaceItemIdentifier {
        get {
            AtomicKitPending.note("NSTableColumn.identifier")
            return pendingIdentifier
        }
        set {
            AtomicKitPending.note("NSTableColumn.identifier")
            pendingIdentifier = newValue
        }
    }

    private var pendingTitle: String = ""

    /// The text displayed in the column header.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var title: String {
        get {
            AtomicKitPending.note("NSTableColumn.title")
            return pendingTitle
        }
        set {
            AtomicKitPending.note("NSTableColumn.title")
            pendingTitle = newValue
        }
    }

    private var pendingWidth: AtomicGraphics.CGFloat = 0

    /// The width of the column.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var width: AtomicGraphics.CGFloat {
        get {
            AtomicKitPending.note("NSTableColumn.width")
            return pendingWidth
        }
        set {
            AtomicKitPending.note("NSTableColumn.width")
            pendingWidth = newValue
        }
    }

    /// Creates a table column with an identifier.
    ///
    /// - Note: Pending in AtomicKit: Stores the identifier.
    public init(identifier: NSUserInterfaceItemIdentifier) {
        AtomicKitPending.note("NSTableColumn.init(identifier:)")
        pendingIdentifier = identifier
        super.init()
    }
}
#endif
