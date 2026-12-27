#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// A view that arranges data in rows and columns.
///
/// - Note: Pending in AtomicKit: Stores table configuration. Row layout, selection and input are pending.
open class NSTableView: NSControl {
    /// A string used to identify saved table settings.
    public typealias AutosaveName = String

    /// The presentation style for table rows.
    public enum Style: Int, Sendable {
        /// Chooses a style from context.
        case automatic = 0
        /// Uses the full table width.
        case fullWidth = 1
        /// Insets the row contents.
        case inset = 2
        /// Uses a source list appearance.
        case sourceList = 3
        /// Uses a plain appearance.
        case plain = 4
    }

    /// Effects requested for changes to displayed rows.
    public struct AnimationOptions: OptionSet, Sendable {
        /// The value that encodes the requested effects.
        public let rawValue: UInt

        /// Creates an option set from the encoded effects.
        public init(rawValue: UInt) {
            self.rawValue = rawValue
        }
    }

    weak var pendingDelegate: AnyObject?

    /// The delegate supplying table presentation and selection callbacks.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var delegate: (any NSTableViewDelegate)? {
        get {
            AtomicKitPending.note("NSTableView.delegate")
            return pendingDelegate as? any NSTableViewDelegate
        }
        set {
            AtomicKitPending.note("NSTableView.delegate")
            pendingDelegate = newValue
        }
    }

    weak var pendingDataSource: AnyObject?

    /// The source of the table rows.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var dataSource: (any NSTableViewDataSource)? {
        get {
            AtomicKitPending.note("NSTableView.dataSource")
            return pendingDataSource as? any NSTableViewDataSource
        }
        set {
            AtomicKitPending.note("NSTableView.dataSource")
            pendingDataSource = newValue
        }
    }

    private var pendingHeaderView: NSTableHeaderView?

    /// The view displaying the column headers.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var headerView: NSTableHeaderView? {
        get {
            AtomicKitPending.note("NSTableView.headerView")
            return pendingHeaderView
        }
        set {
            AtomicKitPending.note("NSTableView.headerView")
            pendingHeaderView = newValue
        }
    }

    private var pendingBackgroundColor: NSColor = .clear

    /// The color behind the table rows.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var backgroundColor: NSColor {
        get {
            AtomicKitPending.note("NSTableView.backgroundColor")
            return pendingBackgroundColor
        }
        set {
            AtomicKitPending.note("NSTableView.backgroundColor")
            pendingBackgroundColor = newValue
        }
    }

    private var pendingAllowsMultipleSelection: Bool = false

    /// Whether multiple rows may be selected.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var allowsMultipleSelection: Bool {
        get {
            AtomicKitPending.note("NSTableView.allowsMultipleSelection")
            return pendingAllowsMultipleSelection
        }
        set {
            AtomicKitPending.note("NSTableView.allowsMultipleSelection")
            pendingAllowsMultipleSelection = newValue
        }
    }

    private var pendingAutosaveName: NSTableView.AutosaveName?

    /// The key for saved table settings.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var autosaveName: NSTableView.AutosaveName? {
        get {
            AtomicKitPending.note("NSTableView.autosaveName")
            return pendingAutosaveName
        }
        set {
            AtomicKitPending.note("NSTableView.autosaveName")
            pendingAutosaveName = newValue
        }
    }

    private var pendingStyle: NSTableView.Style = .automatic

    /// The appearance of the table.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var style: NSTableView.Style {
        get {
            AtomicKitPending.note("NSTableView.style")
            return pendingStyle
        }
        set {
            AtomicKitPending.note("NSTableView.style")
            pendingStyle = newValue
        }
    }

    private var pendingRowHeight: AtomicGraphics.CGFloat = 0

    /// The default height of a row.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var rowHeight: AtomicGraphics.CGFloat {
        get {
            AtomicKitPending.note("NSTableView.rowHeight")
            return pendingRowHeight
        }
        set {
            AtomicKitPending.note("NSTableView.rowHeight")
            pendingRowHeight = newValue
        }
    }

    private var pendingDoubleAction: Selector?

    /// The selector associated with a double-click.
    ///
    /// - Note: Pending in AtomicKit: Stores the selector. Invoking it requires a Swift action dispatch mechanism.
    open var doubleAction: Selector? {
        get {
            AtomicKitPending.note("NSTableView.doubleAction")
            return pendingDoubleAction
        }
        set {
            AtomicKitPending.note("NSTableView.doubleAction")
            pendingDoubleAction = newValue
        }
    }

    private var pendingTableColumns: [NSTableColumn] = []

    /// The columns attached to the table.
    ///
    /// - Note: Pending in AtomicKit: Returns the stored columns.
    open var tableColumns: [NSTableColumn] {
        AtomicKitPending.note("NSTableView.tableColumns")
        return pendingTableColumns
    }

    /// The number of rows in the table.
    ///
    /// - Note: Pending in AtomicKit: Returns zero.
    open var numberOfRows: Int {
        AtomicKitPending.note("NSTableView.numberOfRows")
        return 0
    }

    /// The index of the selected row.
    ///
    /// - Note: Pending in AtomicKit: Returns -1.
    open var selectedRow: Int {
        AtomicKitPending.note("NSTableView.selectedRow")
        return -1
    }

    /// The indexes of all selected rows.
    ///
    /// - Note: Pending in AtomicKit: Returns an empty set.
    open var selectedRowIndexes: IndexSet {
        AtomicKitPending.note("NSTableView.selectedRowIndexes")
        return []
    }

    /// The row index hit by the last click.
    ///
    /// - Note: Pending in AtomicKit: Returns -1.
    open var clickedRow: Int {
        AtomicKitPending.note("NSTableView.clickedRow")
        return -1
    }

    /// Creates the view at the given frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes an empty view configuration.
    public override init(frame frameRect: NSRect) {
        AtomicKitPending.note("NSTableView.init(frame:)")
        super.init(frame: frameRect)
    }

    /// Creates a view with a zero frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes an empty view configuration.
    public convenience init() {
        AtomicKitPending.note("NSTableView.init()")
        self.init(frame: .zero)
    }

    /// Attaches a column to the table.
    ///
    /// - Note: Pending in AtomicKit: Stores the column for later lookup.
    open func addTableColumn(_ tableColumn: NSTableColumn) {
        AtomicKitPending.note("NSTableView.addTableColumn(_:)")
        pendingTableColumns.append(tableColumn)
    }

    /// Requeries the data source and reloads rows.
    ///
    /// - Note: Pending in AtomicKit: Requires table rendering.
    open func reloadData() {
        AtomicKitPending.note("NSTableView.reloadData()")
    }

    /// Selects rows by index.
    ///
    /// - Note: Pending in AtomicKit: Requires table selection support.
    open func selectRowIndexes(_ indexes: IndexSet, byExtendingSelection extend: Bool) {
        AtomicKitPending.note("NSTableView.selectRowIndexes(_:byExtendingSelection:)")
    }

    /// Clears selection for a row.
    ///
    /// - Note: Pending in AtomicKit: Requires table selection support.
    open func deselectRow(_ row: Int) {
        AtomicKitPending.note("NSTableView.deselectRow(_:)")
    }

    /// Scrolls the table to reveal a row.
    ///
    /// - Note: Pending in AtomicKit: Requires table scrolling.
    open func scrollRowToVisible(_ row: Int) {
        AtomicKitPending.note("NSTableView.scrollRowToVisible(_:)")
    }

    /// Configures the drag operations offered for rows.
    ///
    /// - Note: Pending in AtomicKit: Requires table drag behavior.
    open func setDraggingSourceOperationMask(_ mask: NSDragOperation, forLocal isLocal: Bool) {
        AtomicKitPending.note("NSTableView.setDraggingSourceOperationMask(_:forLocal:)")
    }

    /// Finds the rows intersecting a rectangle.
    ///
    /// - Note: Pending in AtomicKit: Returns an empty range.
    open func rows(in rect: NSRect) -> NSRange {
        AtomicKitPending.note("NSTableView.rows(in:)")
        return NSRange(location: 0, length: 0)
    }

    /// Returns the frame of a row.
    ///
    /// - Note: Pending in AtomicKit: Returns an empty rectangle.
    open func rect(ofRow row: Int) -> NSRect {
        AtomicKitPending.note("NSTableView.rect(ofRow:)")
        return .zero
    }

    /// Hides rows at the given indexes.
    ///
    /// - Note: Pending in AtomicKit: Requires table row layout.
    open func hideRows(at indexes: IndexSet, withAnimation rowAnimation: NSTableView.AnimationOptions = []) {
        AtomicKitPending.note("NSTableView.hideRows(at:withAnimation:)")
    }

    /// Invalidates the height of the specified rows.
    ///
    /// - Note: Pending in AtomicKit: Requires table row layout.
    open func noteHeightOfRows(withIndexesChanged indexSet: IndexSet) {
        AtomicKitPending.note("NSTableView.noteHeightOfRows(withIndexesChanged:)")
    }

    /// Looks up the view at a table coordinate.
    ///
    /// - Note: Pending in AtomicKit: Returns nil.
    open func view(atColumn column: Int, row: Int, makeIfNecessary: Bool) -> NSView? {
        AtomicKitPending.note("NSTableView.view(atColumn:row:makeIfNecessary:)")
        return nil
    }
}

/// The area above a table that displays column headers.
///
/// - Note: Pending in AtomicKit: Provides the type accepted by the table header property.
open class NSTableHeaderView: NSView {
    /// Creates the view at the given frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes an empty view configuration.
    public override init(frame frameRect: NSRect) {
        AtomicKitPending.note("NSTableHeaderView.init(frame:)")
        super.init(frame: frameRect)
    }

    /// Creates a view with a zero frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes an empty view configuration.
    public convenience init() {
        AtomicKitPending.note("NSTableHeaderView.init()")
        self.init(frame: .zero)
    }
}
#endif
