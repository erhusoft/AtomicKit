#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// Describes a column displayed by a table (`AppKit.NSTableColumn`).
@MainActor
open class NSTableColumn: NSObject {
    /// How a column may change width (`AppKit.NSTableColumn.ResizingOptions`).
    public struct ResizingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        /// The table changes its width when it changes its own.
        public static let autoresizingMask = ResizingOptions(rawValue: 1)
        /// The user may drag its edge.
        public static let userResizingMask = ResizingOptions(rawValue: 2)
    }

    /// The stable identifier of the column (`AppKit.NSTableColumn.identifier`).
    open var identifier: NSUserInterfaceItemIdentifier

    /// The text displayed in the column header (`AppKit.NSTableColumn.title`).
    open var title: String = ""

    /// The table the column belongs to (`AppKit.NSTableColumn.tableView`).
    open internal(set) weak var tableView: NSTableView?

    /// The width of the column, between its minimum and maximum (`AppKit.NSTableColumn.width`). Changing it places
    /// the cells of the table again.
    open var width: AtomicGraphics.CGFloat {
        get { storedWidth }
        set {
            let clamped = min(max(newValue, minWidth), maxWidth)
            guard clamped != storedWidth else { return }
            storedWidth = clamped
            tableView?.columnDidResize(self)
        }
    }

    private var storedWidth: AtomicGraphics.CGFloat = 100

    /// The least width of the column (`AppKit.NSTableColumn.minWidth`).
    open var minWidth: AtomicGraphics.CGFloat = 10 {
        didSet { if storedWidth < minWidth { width = minWidth } }
    }

    /// The greatest width of the column (`AppKit.NSTableColumn.maxWidth`).
    open var maxWidth: AtomicGraphics.CGFloat = .greatestFiniteMagnitude {
        didSet { if storedWidth > maxWidth { width = maxWidth } }
    }

    /// How the column may change width (`AppKit.NSTableColumn.resizingMask`).
    open var resizingMask: NSTableColumn.ResizingOptions = [.autoresizingMask, .userResizingMask]

    /// Whether the column is left out of the table (`AppKit.NSTableColumn.isHidden`).
    open var isHidden: Bool = false {
        didSet {
            guard isHidden != oldValue else { return }
            tableView?.columnsDidChange()
        }
    }

    /// Whether the cells of the column may be edited (`AppKit.NSTableColumn.isEditable`).
    open var isEditable: Bool = true

    /// The text shown when the pointer rests on the header (`AppKit.NSTableColumn.headerToolTip`).
    open var headerToolTip: String?

    /// Creates a table column with an identifier (`AppKit.NSTableColumn.init(identifier:)`).
    public init(identifier: NSUserInterfaceItemIdentifier) {
        self.identifier = identifier
        super.init()
    }

    /// The table changes the width as the table changes its own: within the limits, telling whoever listens.
    func setWidthFromTable(_ newWidth: AtomicGraphics.CGFloat) {
        let clamped = min(max(newWidth, minWidth), maxWidth)
        guard clamped != storedWidth else { return }
        storedWidth = clamped
        tableView?.postColumnDidResize(self)
    }
}
#endif
