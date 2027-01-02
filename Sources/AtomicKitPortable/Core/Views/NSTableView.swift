#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// A view that arranges data in rows and columns (`AppKit.NSTableView`).
///
/// It asks its data source for the number of rows and its delegate for the view of each cell, and shows them as real
/// subviews: a row view per row that shows, holding the cell views of that row. Only the rows that show have views;
/// the cell views that scroll out wait, by identifier, for `makeView(withIdentifier:owner:)` to hand them out again.
/// Its coordinates start at the top, as a flipped view's do on the Mac.
open class NSTableView: NSControl {
    /// A string used to identify saved table settings.
    public typealias AutosaveName = String

    /// The presentation style for table rows (`AppKit.NSTableView.Style`).
    public enum Style: Int, Sendable {
        /// Chooses a style from context: the inset style, outside a sidebar.
        case automatic = 0
        /// Uses the full table width.
        case fullWidth = 1
        /// Insets the row contents, with rounded selections and a margin above and below the rows.
        case inset = 2
        /// Uses a source list appearance.
        case sourceList = 3
        /// Uses a plain appearance.
        case plain = 4
    }

    /// How a selected row is highlighted (`AppKit.NSTableView.SelectionHighlightStyle`).
    public enum SelectionHighlightStyle: Int, Sendable {
        /// No highlight.
        case none = -1
        /// The standard highlight.
        case regular = 0
        /// The highlight of a source list.
        case sourceList = 1
    }

    /// How the columns follow a change of the width of the table (`AppKit.NSTableView.ColumnAutoresizingStyle`).
    public enum ColumnAutoresizingStyle: UInt, Sendable {
        case noColumnAutoresizing = 0
        case uniformColumnAutoresizingStyle = 1
        case sequentialColumnAutoresizingStyle = 2
        case reverseSequentialColumnAutoresizingStyle = 3
        case lastColumnOnlyAutoresizingStyle = 4
        case firstColumnOnlyAutoresizingStyle = 5
    }

    /// Effects requested for changes to displayed rows (`AppKit.NSTableView.AnimationOptions`).
    public struct AnimationOptions: OptionSet, Sendable {
        /// The value that encodes the requested effects.
        public let rawValue: UInt

        /// Creates an option set from the encoded effects.
        public init(rawValue: UInt) {
            self.rawValue = rawValue
        }

        public static let effectFade = AnimationOptions(rawValue: 0x1)
        public static let effectGap = AnimationOptions(rawValue: 0x2)
        public static let slideUp = AnimationOptions(rawValue: 0x10)
        public static let slideDown = AnimationOptions(rawValue: 0x20)
        public static let slideLeft = AnimationOptions(rawValue: 0x30)
        public static let slideRight = AnimationOptions(rawValue: 0x40)
    }

    /// Posted after the selection changed (`AppKit.NSTableView.selectionDidChangeNotification`).
    open class var selectionDidChangeNotification: Notification.Name { Notification.Name("NSTableViewSelectionDidChangeNotification") }
    /// Posted while a click changes the selection (`AppKit.NSTableView.selectionIsChangingNotification`).
    open class var selectionIsChangingNotification: Notification.Name { Notification.Name("NSTableViewSelectionIsChangingNotification") }

    weak var delegateStorage: AnyObject?
    weak var dataSourceStorage: AnyObject?

    /// The delegate supplying table presentation and selection callbacks (`AppKit.NSTableView.delegate`). An outline
    /// has its own, which is the one its name finds there.
    @_disfavoredOverload
    open var delegate: (any NSTableViewDelegate)? {
        get { delegateStorage as? any NSTableViewDelegate }
        set {
            delegateStorage = newValue
            delegateDidChange()
        }
    }

    /// The source of the table rows (`AppKit.NSTableView.dataSource`). An outline has its own, which is the one its
    /// name finds there.
    @_disfavoredOverload
    open var dataSource: (any NSTableViewDataSource)? {
        get { dataSourceStorage as? any NSTableViewDataSource }
        set {
            dataSourceStorage = newValue
            dataSourceDidChange()
        }
    }

    /// The view displaying the column headers (`AppKit.NSTableView.headerView`). Headers are not drawn yet.
    open var headerView: NSTableHeaderView? = NSTableHeaderView()

    /// The color behind the rows (`AppKit.NSTableView.backgroundColor`).
    open var backgroundColor: NSColor = .controlBackgroundColor {
        didSet { needsDisplay = true }
    }

    /// Whether the user may select several rows (`AppKit.NSTableView.allowsMultipleSelection`). Code may always
    /// select several, as on the Mac.
    open var allowsMultipleSelection: Bool = false

    /// Whether the user may leave no row selected (`AppKit.NSTableView.allowsEmptySelection`).
    open var allowsEmptySelection: Bool = true

    /// The key for saved table settings (`AppKit.NSTableView.autosaveName`).
    open var autosaveName: NSTableView.AutosaveName? {
        didSet { autosaveNameDidChange() }
    }

    /// The appearance of the table (`AppKit.NSTableView.style`). The source list style takes its own highlight; in an
    /// outline it also takes a narrower spacing between cells, as AppKit does.
    open var style: NSTableView.Style = .automatic {
        didSet {
            guard style != oldValue else { return }
            if self is NSOutlineView {
                intercellSpacing = style == .sourceList ? NSSize(width: 3, height: 0) : NSSize(width: 17, height: 0)
            }
            selectionHighlightStyle = style == .sourceList ? .sourceList : .regular
            geometryDidChange()
        }
    }

    /// The style the table shows: the inset one for `.automatic` (`AppKit.NSTableView.effectiveStyle`).
    open var effectiveStyle: NSTableView.Style { style == .automatic ? .inset : style }

    /// How a selected row is highlighted (`AppKit.NSTableView.selectionHighlightStyle`).
    open var selectionHighlightStyle: NSTableView.SelectionHighlightStyle = .regular {
        didSet { rowAppearanceDidChange() }
    }

    /// The default height of a row (`AppKit.NSTableView.rowHeight`). It holds for the rows whose height the delegate
    /// does not give.
    open var rowHeight: AtomicGraphics.CGFloat = 24 {
        didSet {
            guard rowHeight != oldValue else { return }
            if heights.isUniform { geometryDidChange() }
        }
    }

    /// The space between cells (`AppKit.NSTableView.intercellSpacing`). Its height adds to each row.
    open var intercellSpacing: NSSize = NSSize(width: 17, height: 0) {
        didSet {
            guard intercellSpacing != oldValue else { return }
            geometryDidChange()
        }
    }

    /// How the columns follow a change of width (`AppKit.NSTableView.columnAutoresizingStyle`).
    open var columnAutoresizingStyle: NSTableView.ColumnAutoresizingStyle = .lastColumnOnlyAutoresizingStyle

    /// The selector sent to the target on a double click (`AppKit.NSTableView.doubleAction`).
    open var doubleAction: Selector?

    /// The columns attached to the table (`AppKit.NSTableView.tableColumns`).
    open private(set) var tableColumns: [NSTableColumn] = []

    /// The number of columns (`AppKit.NSTableView.numberOfColumns`).
    open var numberOfColumns: Int { tableColumns.count }

    /// The row hit by the last click, or -1 (`AppKit.NSTableView.clickedRow`).
    open internal(set) var clickedRow: Int = -1

    /// The column hit by the last click, or -1 (`AppKit.NSTableView.clickedColumn`).
    open internal(set) var clickedColumn: Int = -1

    /// Creates the table at the given frame (`AppKit.NSTableView.init(frame:)`).
    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    /// Creates a table with a zero frame.
    public convenience init() {
        self.init(frame: .zero)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSTableView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    open override var acceptsFirstResponder: Bool { true }
    open override var isFlipped: Bool { true }

    /// The table takes the clicks with the right button over its rows and their cells, as in AppKit, where a cell
    /// view's own menu is not asked.
    override var takesRightMouseDownOfSubviews: Bool { true }

    /// The clicked row and column become those under the click, or -1, and the table gives its menu, even for a click
    /// below the rows (`AppKit.NSTableView.menu(for:)`). They stay after the menu closes, as in AppKit.
    open override func menu(for event: NSEvent) -> NSMenu? {
        let point = event.locationInWindow
        clickedRow = row(at: point)
        clickedColumn = column(at: point)
        return super.menu(for: event)
    }

    // MARK: Rows

    var rowCountCache: Int?

    /// The number of rows (`AppKit.NSTableView.numberOfRows`). The data source is asked once after each reload.
    open var numberOfRows: Int {
        if let rowCountCache { return rowCountCache }
        let count = countRows()
        rowCountCache = count
        return count
    }

    /// Asks the data source how many rows there are; an outline counts its visible items instead.
    func countRows() -> Int {
        max(0, dataSource?.numberOfRows(in: self) ?? 0)
    }

    /// A new delegate gives the views and heights again.
    func delegateDidChange() {
        removeAllRowViews(telling: false)
        heights.invalidateAll()
        geometryDidChange()
    }

    func dataSourceDidChange() {
        reloadData()
    }

    /// Requeries the data source and the delegate, and shows the rows again (`AppKit.NSTableView.reloadData()`).
    /// The selection goes, without a word, as in AppKit's tables of views.
    open func reloadData() {
        removeAllRowViews()
        rowCountCache = nil
        heights.invalidateAll()
        selectedIndexes = []
        lastSelectedRow = -1
        selectionAnchor = -1
        let count = numberOfRows
        hiddenRows = hiddenRows.filteredIndexSet { $0 < count }
        tile()
        needsLayout = true
        needsDisplay = true
    }

    // MARK: Row heights

    /// The heights the delegate gives, with the offsets of the rows summed as far as they are needed.
    struct RowHeights {
        /// Whether every row has the table's `rowHeight`: the delegate gives no heights.
        var isUniform = true
        /// Whether it is known yet whether the delegate gives heights.
        var isKnown = false
        /// The height of each row, when the delegate gives them.
        var values: [AtomicGraphics.CGFloat] = []
        /// The top of each row, from the top of the first, valid below `validOffsets`.
        var offsets: [AtomicGraphics.CGFloat] = []
        var validOffsets = 0

        mutating func invalidateAll() {
            isKnown = false
            values = []
            offsets = []
            validOffsets = 0
        }
    }

    var heights = RowHeights()
    /// The rows hidden by `hideRows`: they have no height.
    open internal(set) var hiddenRows = IndexSet()

    /// The rows hidden with `hideRows(at:withAnimation:)` (`AppKit.NSTableView.hiddenRowIndexes`).
    open var hiddenRowIndexes: IndexSet { hiddenRows }

    /// Set by the default implementation of the height callback: the delegate gives no height of its own.
    var answeredWithDefaultHeight = false

    /// The height the delegate gives to `row`; an outline asks by item.
    func delegateHeight(ofRow row: Int) -> AtomicGraphics.CGFloat {
        delegate?.tableView(self, heightOfRow: row) ?? rowHeight
    }

    /// Learns whether the delegate gives heights, and asks it for every row when it does, as AppKit does.
    func loadHeightsIfNeeded() {
        let count = numberOfRows
        if !heights.isKnown {
            heights.isKnown = true
            heights.isUniform = true
            guard count > 0, delegateStorage != nil else { return }
            answeredWithDefaultHeight = false
            let first = delegateHeight(ofRow: 0)
            guard !answeredWithDefaultHeight else { return }
            heights.isUniform = false
            var values = [AtomicGraphics.CGFloat]()
            values.reserveCapacity(count)
            values.append(first)
            for row in 1..<count { values.append(delegateHeight(ofRow: row)) }
            heights.values = values
            heights.offsets = []
            heights.validOffsets = 0
        }
    }

    /// The height of the content of `row`, without the spacing; zero when it is hidden.
    func contentHeight(ofRow row: Int) -> AtomicGraphics.CGFloat {
        loadHeightsIfNeeded()
        if hiddenRows.contains(row) { return 0 }
        return heights.isUniform ? rowHeight : heights.values[row]
    }

    /// The height a row takes: its content and the spacing below it, or nothing when it is hidden.
    func fullHeight(ofRow row: Int) -> AtomicGraphics.CGFloat {
        hiddenRows.contains(row) ? 0 : contentHeight(ofRow: row) + intercellSpacing.height
    }

    /// The top of `row`, from the top of the first row.
    func offset(ofRow row: Int) -> AtomicGraphics.CGFloat {
        loadHeightsIfNeeded()
        if heights.isUniform {
            let shown = row - (hiddenRows.isEmpty ? 0 : hiddenRows.count(in: 0..<row))
            return AtomicGraphics.CGFloat(shown) * (rowHeight + intercellSpacing.height)
        }
        let count = heights.values.count
        if heights.offsets.count != count + 1 {
            heights.offsets = [AtomicGraphics.CGFloat](repeating: 0, count: count + 1)
            heights.validOffsets = 0
        }
        if row >= heights.validOffsets {
            // Only what lies below the last change is summed again.
            var index = max(0, heights.validOffsets - 1)
            if heights.validOffsets == 0 { heights.offsets[0] = 0 }
            while index < count {
                heights.offsets[index + 1] = heights.offsets[index] + fullHeight(ofRow: index)
                index += 1
            }
            heights.validOffsets = count + 1
        }
        return heights.offsets[max(0, min(row, count))]
    }

    /// The height of all the rows together.
    var totalRowsHeight: AtomicGraphics.CGFloat { offset(ofRow: numberOfRows) }

    /// Rows inserted at `row`: their heights are asked, and the offsets below them are summed again when needed.
    func rowsInserted(at row: Int, count: Int) {
        guard count > 0 else { return }
        if let rowCountCache { self.rowCountCache = rowCountCache + count }
        hiddenRows.shift(startingAt: row, by: count)
        if heights.isKnown, !heights.isUniform {
            var added = [AtomicGraphics.CGFloat]()
            added.reserveCapacity(count)
            for index in row..<(row + count) { added.append(delegateHeight(ofRow: index)) }
            heights.values.insert(contentsOf: added, at: row)
            heights.validOffsets = min(heights.validOffsets, row)
        }
        shiftRowViews(startingAt: row, by: count)
        shiftSelection(startingAt: row, by: count)
    }

    /// Rows taken out at `range`; selected ones go out of the selection. Returns whether the selection lost rows.
    @discardableResult
    func rowsRemoved(_ range: Range<Int>) -> Bool {
        guard !range.isEmpty else { return false }
        if let rowCountCache { self.rowCountCache = rowCountCache - range.count }
        hiddenRows.remove(integersIn: range)
        hiddenRows.shift(startingAt: range.upperBound, by: -range.count)
        if heights.isKnown, !heights.isUniform {
            heights.values.removeSubrange(range)
            heights.validOffsets = min(heights.validOffsets, range.lowerBound)
        }
        for row in range { if let view = rowViews.removeValue(forKey: row) { retire(view, row: row) } }
        shiftRowViews(startingAt: range.upperBound, by: -range.count)
        return removeFromSelection(range)
    }

    /// Asks the delegate again for the height of the given rows (`AppKit.NSTableView.noteHeightOfRows(withIndexesChanged:)`).
    open func noteHeightOfRows(withIndexesChanged indexSet: IndexSet) {
        loadHeightsIfNeeded()
        guard !heights.isUniform else { return }
        let count = heights.values.count
        for row in indexSet where row >= 0 && row < count {
            heights.values[row] = delegateHeight(ofRow: row)
            heights.validOffsets = min(heights.validOffsets, row)
        }
        tile()
        needsLayout = true
    }

    /// Asks the data source for the number of rows again (`AppKit.NSTableView.noteNumberOfRowsChanged()`).
    open func noteNumberOfRowsChanged() {
        rowCountCache = nil
        heights.invalidateAll()
        tile()
        needsLayout = true
    }

    /// Hides rows: they keep their index and take no height (`AppKit.NSTableView.hideRows(at:withAnimation:)`).
    open func hideRows(at indexes: IndexSet, withAnimation rowAnimation: NSTableView.AnimationOptions = []) {
        let valid = indexes.filteredIndexSet { $0 >= 0 && $0 < numberOfRows }
        guard !valid.isSubset(of: hiddenRows) else { return }
        hiddenRows.formUnion(valid)
        heights.validOffsets = min(heights.validOffsets, valid.first ?? 0)
        geometryDidChange()
    }

    /// Shows rows hidden with `hideRows` again (`AppKit.NSTableView.unhideRows(at:withAnimation:)`).
    open func unhideRows(at indexes: IndexSet, withAnimation rowAnimation: NSTableView.AnimationOptions = []) {
        let shown = hiddenRows.intersection(indexes)
        guard !shown.isEmpty else { return }
        hiddenRows.subtract(shown)
        heights.validOffsets = min(heights.validOffsets, shown.first ?? 0)
        geometryDidChange()
    }

    // MARK: Geometry

    /// The margin above the first row and below the last: the inset style leaves one.
    var verticalInset: AtomicGraphics.CGFloat { effectiveStyle == .inset ? 10 : 0 }
    /// The margin below the rows: the source list style leaves one.
    var bottomInset: AtomicGraphics.CGFloat { effectiveStyle == .sourceList ? 10 : 0 }
    /// Where the first column starts: the inset and source list styles leave a margin at the sides.
    var horizontalInset: AtomicGraphics.CGFloat { effectiveStyle == .inset || effectiveStyle == .sourceList ? 10 : 0 }
    /// What a column takes beyond its width: the spacing in the plain style, a fixed padding in the others.
    var columnPadding: AtomicGraphics.CGFloat { effectiveStyle == .plain ? intercellSpacing.width : 12 }
    /// Where the cell starts inside its column.
    var cellInset: AtomicGraphics.CGFloat { effectiveStyle == .plain ? (intercellSpacing.width / 2).rounded(.down) : 6 }

    /// The width the columns take together, with the margins of the style.
    var columnsWidth: AtomicGraphics.CGFloat {
        tableColumns.filter { !$0.isHidden }.reduce(2 * horizontalInset) { $0 + $1.width + columnPadding }
    }

    /// The frame of a row (`AppKit.NSTableView.rect(ofRow:)`): the whole width of the table, its height and the
    /// spacing below it. A row that does not exist has an empty rectangle.
    open func rect(ofRow row: Int) -> NSRect {
        guard row >= 0, row < numberOfRows else { return .zero }
        return NSRect(x: 0, y: verticalInset + offset(ofRow: row), width: bounds.width, height: fullHeight(ofRow: row))
    }

    /// The frame of a column, as tall as the table (`AppKit.NSTableView.rect(ofColumn:)`).
    open func rect(ofColumn column: Int) -> NSRect {
        guard column >= 0, column < tableColumns.count, !tableColumns[column].isHidden else { return .zero }
        var x = horizontalInset
        for index in 0..<column where !tableColumns[index].isHidden { x += tableColumns[index].width + columnPadding }
        return NSRect(x: x, y: 0, width: tableColumns[column].width + columnPadding, height: bounds.height)
    }

    /// The frame of the cell at a column and row (`AppKit.NSTableView.frameOfCell(atColumn:row:)`).
    open func frameOfCell(atColumn column: Int, row: Int) -> NSRect {
        let rowRect = rect(ofRow: row), columnRect = rect(ofColumn: column)
        guard rowRect != .zero, columnRect != .zero else { return .zero }
        let spacing = intercellSpacing.height
        return NSRect(x: columnRect.minX + cellInset, y: rowRect.minY + (spacing / 2).rounded(.down),
                      width: tableColumns[column].width, height: max(0, rowRect.height - spacing))
    }

    /// The rows that cross a rectangle, as a range (`AppKit.NSTableView.rows(in:)`).
    open func rows(in rect: NSRect) -> NSRange {
        let count = numberOfRows
        guard count > 0, rect.height > 0 else { return NSRange(location: 0, length: 0) }
        let top = rect.minY - verticalInset, bottom = rect.maxY - verticalInset
        guard bottom > 0, top < totalRowsHeight else { return NSRange(location: 0, length: 0) }
        let first = firstRow(endingBelow: top)
        let last = firstRow(endingBelow: bottom - 0.000_001)
        guard first < count else { return NSRange(location: 0, length: 0) }
        return NSRange(location: first, length: min(count - 1, last) - first + 1)
    }

    /// The first row whose bottom is below `y` (from the top of the first row), skipping rows with no height.
    private func firstRow(endingBelow y: AtomicGraphics.CGFloat) -> Int {
        var low = 0, high = numberOfRows
        while low < high {
            let middle = (low + high) / 2
            if offset(ofRow: middle + 1) > y { high = middle } else { low = middle + 1 }
        }
        return low
    }

    /// The row under a point, or -1 (`AppKit.NSTableView.row(at:)`).
    open func row(at point: NSPoint) -> Int {
        guard point.x >= 0, point.x < bounds.width else { return -1 }
        let y = point.y - verticalInset
        guard y >= 0, y < totalRowsHeight else { return -1 }
        let row = firstRow(endingBelow: y)
        return row < numberOfRows ? row : -1
    }

    /// The column under a point, or -1 (`AppKit.NSTableView.column(at:)`).
    open func column(at point: NSPoint) -> Int {
        for index in tableColumns.indices {
            let place = rect(ofColumn: index)
            if place.width > 0, point.x >= place.minX, point.x < place.maxX { return index }
        }
        return -1
    }

    /// The index of the column with the given identifier, or -1 (`AppKit.NSTableView.column(withIdentifier:)`).
    open func column(withIdentifier identifier: NSUserInterfaceItemIdentifier) -> Int {
        tableColumns.firstIndex { $0.identifier == identifier } ?? -1
    }

    /// The column with the given identifier (`AppKit.NSTableView.tableColumn(withIdentifier:)`).
    open func tableColumn(withIdentifier identifier: NSUserInterfaceItemIdentifier) -> NSTableColumn? {
        tableColumns.first { $0.identifier == identifier }
    }

    /// Attaches a column to the table (`AppKit.NSTableView.addTableColumn(_:)`).
    open func addTableColumn(_ tableColumn: NSTableColumn) {
        tableColumn.tableView = self
        tableColumns.append(tableColumn)
        columnsDidChange()
    }

    /// Takes a column off the table (`AppKit.NSTableView.removeTableColumn(_:)`).
    open func removeTableColumn(_ tableColumn: NSTableColumn) {
        guard let index = tableColumns.firstIndex(where: { $0 === tableColumn }) else { return }
        tableColumns.remove(at: index)
        tableColumn.tableView = nil
        columnsDidChange()
    }

    func columnsDidChange() {
        removeAllRowViews()
        geometryDidChange()
    }

    /// The width of a column changed.
    func columnDidResize(_ column: NSTableColumn) {
        geometryDidChange()
        postColumnDidResize(column)
    }

    /// Tells that a column changed width; an outline tells its delegate too.
    func postColumnDidResize(_ column: NSTableColumn) {
        let notification = Notification(name: NSTableView.columnDidResizeNotification, object: self,
                                        userInfo: ["NSTableColumn": column])
        delegate?.tableViewColumnDidResize(notification)
        NotificationCenter.default.post(notification)
    }

    /// Posted when a column changes width (`AppKit.NSTableView.columnDidResizeNotification`).
    open class var columnDidResizeNotification: Notification.Name { Notification.Name("NSTableViewColumnDidResizeNotification") }

    /// What places the rows changed: the frame and the rows that show follow.
    func geometryDidChange() {
        tile()
        needsLayout = true
        needsDisplay = true
    }

    /// The width of the viewport the table lived in when it was last placed; nil before the first time.
    private var lastViewportWidth: AtomicGraphics.CGFloat?

    /// Sizes the table to its rows and to the viewport that holds it (`AppKit.NSTableView.tile()`): as wide as the
    /// viewport, or as its columns when nothing holds it; as tall as its rows, and at least as what shows of the
    /// viewport. When the viewport changes width after the first time, the columns follow it by
    /// `columnAutoresizingStyle`.
    open func tile() {
        var size = NSSize(width: columnsWidth, height: verticalInset + totalRowsHeight + bottomInset)
        if let clipView = superview as? NSClipView {
            let viewport = clipView.frame.width
            if let lastViewportWidth, lastViewportWidth != viewport {
                // Noted first: a delegate that hears of the new widths may ask the table to place itself again.
                self.lastViewportWidth = viewport
                autoresizeColumns(fromWidth: frame.width, toWidth: viewport)
                needsLayout = true
            }
            lastViewportWidth = viewport
            size.width = max(viewport, columnsWidth)
            let shown = clipView.frame.height - clipView.contentInsets.top - clipView.contentInsets.bottom
            size.height = max(size.height, shown)
        }
        if frame.size != size {
            frame.size = size
        }
    }

    /// The columns follow a change of the table's width, as `columnAutoresizingStyle` says. A column that is left
    /// wider than it needs when the table grows keeps its width, unless the columns filled the table exactly.
    private func autoresizeColumns(fromWidth old: AtomicGraphics.CGFloat, toWidth new: AtomicGraphics.CGFloat) {
        let visible = tableColumns.filter { !$0.isHidden && $0.resizingMask.contains(.autoresizingMask) }
        guard !visible.isEmpty, columnAutoresizingStyle != .noColumnAutoresizing else { return }
        let total = columnsWidth
        guard new < total || abs(old - total) < 0.5 else { return }
        var delta = new - total
        let order: [NSTableColumn]
        switch columnAutoresizingStyle {
        case .firstColumnOnlyAutoresizingStyle: order = [visible[0]]
        case .lastColumnOnlyAutoresizingStyle: order = [visible[visible.count - 1]]
        case .sequentialColumnAutoresizingStyle: order = visible.reversed()
        case .reverseSequentialColumnAutoresizingStyle: order = visible
        case .uniformColumnAutoresizingStyle, .noColumnAutoresizing:
            let share = delta / AtomicGraphics.CGFloat(visible.count)
            for column in visible { column.setWidthFromTable(column.width + share) }
            return
        }
        for column in order where delta != 0 {
            let before = column.width
            column.setWidthFromTable(before + delta)
            delta -= column.width - before
        }
    }

    open override func layout() {
        super.layout()
        updateVisibleRows()
    }

    /// The viewport scrolled: other rows show.
    func visibleRectDidChange() {
        needsLayout = true
    }

    // MARK: Row views

    /// The row views that show, by row.
    var rowViews: [Int: NSTableRowView] = [:]
    /// The cell views that left, by identifier, for `makeView(withIdentifier:owner:)`.
    private var reusableViews: [NSUserInterfaceItemIdentifier: [NSView]] = [:]
    /// Row views of the table's own kind that left, to be used again.
    private var reusableRowViews: [NSTableRowView] = []

    /// A cell view that left the table with this identifier, or nil (`AppKit.NSTableView.makeView(withIdentifier:owner:)`).
    open func makeView(withIdentifier identifier: NSUserInterfaceItemIdentifier, owner: Any?) -> NSView? {
        guard var queue = reusableViews[identifier], let view = queue.popLast() else { return nil }
        reusableViews[identifier] = queue
        return view
    }

    /// The row view of a row, made if it is needed and the row exists (`AppKit.NSTableView.rowView(atRow:makeIfNecessary:)`).
    open func rowView(atRow row: Int, makeIfNecessary: Bool) -> NSTableRowView? {
        if let view = rowViews[row] { return view }
        guard makeIfNecessary, row >= 0, row < numberOfRows else { return nil }
        return makeRowView(forRow: row)
    }

    /// The cell view at a column and row, made if it is needed (`AppKit.NSTableView.view(atColumn:row:makeIfNecessary:)`).
    /// AppKit raises for a row that does not exist; this returns nil.
    open func view(atColumn column: Int, row: Int, makeIfNecessary: Bool) -> NSView? {
        guard column >= 0, column < tableColumns.count else { return nil }
        return rowView(atRow: row, makeIfNecessary: makeIfNecessary)?.view(atColumn: column) as? NSView
    }

    /// The row of a view the table shows, or of a view inside one, or -1 (`AppKit.NSTableView.row(for:)`).
    open func row(for view: NSView) -> Int {
        var current: NSView? = view
        while let candidate = current, candidate !== self {
            if let rowView = candidate as? NSTableRowView, rowView.superview === self {
                return rowViews.first { $0.value === rowView }?.key ?? -1
            }
            current = candidate.superview
        }
        return -1
    }

    /// The column of a cell view the table shows, or of a view inside one, or -1 (`AppKit.NSTableView.column(for:)`).
    open func column(for view: NSView) -> Int {
        var current: NSView? = view
        while let candidate = current, candidate !== self {
            if let rowView = candidate.superview as? NSTableRowView, rowView.superview === self {
                return rowView.cellViews.firstIndex { $0 === candidate } ?? -1
            }
            current = candidate.superview
        }
        return -1
    }

    /// Calls `handler` with each row view that shows, in the order of the rows
    /// (`AppKit.NSTableView.enumerateAvailableRowViews(_:)`).
    open func enumerateAvailableRowViews(_ handler: (NSTableRowView, Int) -> Void) {
        for row in rowViews.keys.sorted() { if let view = rowViews[row] { handler(view, row) } }
    }

    /// The row view the delegate gives for `row`; an outline asks by item.
    func delegateRowView(forRow row: Int) -> NSTableRowView? {
        delegate?.tableView(self, rowViewForRow: row)
    }

    /// The cell view the delegate gives; an outline asks by item.
    func delegateView(for column: NSTableColumn?, row: Int) -> NSView? {
        delegate?.tableView(self, viewFor: column, row: row)
    }

    func delegateDidAdd(_ rowView: NSTableRowView, forRow row: Int) {
        delegate?.tableView(self, didAdd: rowView, forRow: row)
    }

    func delegateDidRemove(_ rowView: NSTableRowView, forRow row: Int) {
        delegate?.tableView(self, didRemove: rowView, forRow: row)
    }

    /// Makes the row view of `row`, with its cells, and puts it in the table, as AppKit does: the row view, then the
    /// cells, then the delegate hears it was added.
    @discardableResult
    func makeRowView(forRow row: Int) -> NSTableRowView {
        let rowView = delegateRowView(forRow: row) ?? (reusableRowViews.popLast() ?? NSTableRowView(frame: .zero))
        rowView.frame = rect(ofRow: row)
        var cells: [NSView?] = []
        for (index, column) in tableColumns.enumerated() {
            guard !column.isHidden, let cell = delegateView(for: column, row: row) else { cells.append(nil); continue }
            if cell.superview !== rowView { rowView.addSubview(cell) }
            cell.frame = cellFrame(inRowView: rowView, column: index, row: row)
            cells.append(cell)
        }
        rowView.cellViews = cells
        rowViews[row] = rowView
        addSubview(rowView)
        configure(rowView, forRow: row)
        delegateDidAdd(rowView, forRow: row)
        return rowView
    }

    /// The frame of a cell inside its row view.
    func cellFrame(inRowView rowView: NSTableRowView, column: Int, row: Int) -> NSRect {
        let cell = frameOfCell(atColumn: column, row: row)
        return NSRect(x: cell.minX, y: cell.minY - rowView.frame.minY, width: cell.width, height: cell.height)
    }

    /// Tells a row view its state: selection, the rows beside it, emphasis and style.
    func configure(_ rowView: NSTableRowView, forRow row: Int) {
        rowView.tableStyle = effectiveStyle
        rowView.selectionHighlightStyle = selectionHighlightStyle
        rowView.isEmphasized = isShowingFocus
        rowView.isSelected = selectedIndexes.contains(row)
        rowView.isPreviousRowSelected = row > 0 && selectedIndexes.contains(row - 1)
        rowView.isNextRowSelected = selectedIndexes.contains(row + 1)
    }

    /// Takes a row view out of the table: its cells wait for reuse, and the delegate hears it.
    private func retire(_ rowView: NSTableRowView, row: Int, telling: Bool = true) {
        if telling { delegateDidRemove(rowView, forRow: row) }
        for cell in rowView.cellViews {
            guard let cell else { continue }
            if let identifier = cell.identifier {
                cell.removeFromSuperview()
                reusableViews[identifier, default: []].append(cell)
            }
        }
        rowView.cellViews = []
        rowView.removeFromSuperview()
        if type(of: rowView) == NSTableRowView.self {
            for subview in rowView.subviews { subview.removeFromSuperview() }
            rowView.isSelected = false
            reusableRowViews.append(rowView)
        }
    }

    /// Takes away every row view; `telling` says whether the delegate hears of it, which a new one does not.
    func removeAllRowViews(telling: Bool = true) {
        for row in rowViews.keys.sorted() {
            if let view = rowViews.removeValue(forKey: row) { retire(view, row: row, telling: telling) }
        }
    }

    /// Row views below `row` move by `delta` rows, keeping their views.
    func shiftRowViews(startingAt row: Int, by delta: Int) {
        guard delta != 0, rowViews.keys.contains(where: { $0 >= row }) else { return }
        var moved: [Int: NSTableRowView] = [:]
        for (index, view) in rowViews { moved[index >= row ? index + delta : index] = view }
        rowViews = moved
    }

    /// Takes away the row views of rows that do not show, makes those of the rows that came to show, and places all.
    func updateVisibleRows() {
        let count = numberOfRows
        let shown = rows(in: visibleRect)
        let wanted = shown.length > 0 ? shown.location..<(shown.location + shown.length) : 0..<0
        for row in rowViews.keys.sorted() where !wanted.contains(row) || row >= count {
            if let view = rowViews.removeValue(forKey: row) { retire(view, row: row) }
        }
        for row in wanted {
            if let view = rowViews[row] {
                let place = rect(ofRow: row)
                if view.frame != place { view.frame = place }
                for (index, cell) in view.cellViews.enumerated() {
                    guard let cell else { continue }
                    let frame = cellFrame(inRowView: view, column: index, row: row)
                    if cell.frame != frame { cell.frame = frame }
                }
                configure(view, forRow: row)
            } else {
                makeRowView(forRow: row)
            }
        }
    }

    /// Asks for the cell views of some rows and columns again (`AppKit.NSTableView.reloadData(forRowIndexes:columnIndexes:)`).
    open func reloadData(forRowIndexes rowIndexes: IndexSet, columnIndexes: IndexSet) {
        for row in rowIndexes {
            if let view = rowViews.removeValue(forKey: row) { retire(view, row: row) }
        }
        needsLayout = true
        updateVisibleRows()
    }

    // MARK: Scrolling

    /// Scrolls the least it takes for a row to show whole (`AppKit.NSTableView.scrollRowToVisible(_:)`).
    open func scrollRowToVisible(_ row: Int) {
        scrollToVisible(rect(ofRow: row))
    }

    /// Scrolls the least it takes for a column to show (`AppKit.NSTableView.scrollColumnToVisible(_:)`).
    open func scrollColumnToVisible(_ column: Int) {
        let place = rect(ofColumn: column)
        scrollToVisible(NSRect(x: place.minX, y: visibleRect.minY, width: place.width, height: 1))
    }

    // MARK: Drawing

    /// Paints the background color behind the rows (`AppKit.NSTableView.drawBackground(inClipRect:)`). The source
    /// list style leaves it to what is behind, as the sidebar material does on the Mac.
    open func drawBackground(inClipRect clipRect: NSRect) {
        guard effectiveStyle != .sourceList, backgroundColor.alphaComponent > 0, let context = drawingContext else { return }
        context.setFillColor(backgroundColor.cgColor)
        context.fill(clipRect)
    }

    open override func draw(_ dirtyRect: NSRect) {
        // The rows that show may have changed since the last layout, as when the clip view scrolled: they are placed
        // before they are drawn, which happens right after this. The key window may have changed too.
        updateVisibleRows()
        rowAppearanceDidChange()
        drawBackground(inClipRect: bounds)
    }

    // MARK: Input

    /// The row, column and click count of a mouse down, until its mouse up.
    var pendingClick: (row: Int, column: Int, count: Int)?

    /// A click on an outline's disclosure triangle; a plain table has none.
    func clickedDisclosure(at point: NSPoint, modifiers: NSEventModifierFlags) -> Bool { false }

    open override func mouseDown(with event: NSEvent) {
        handleMouseDown(event)
    }

    open override func mouseUp(with event: NSEvent) {
        if !handleMouseUp(event) { super.mouseUp(with: event) }
    }

    open override func keyDown(with event: NSEvent) {
        if !handleKeyDown(event) { super.keyDown(with: event) }
    }

    // MARK: Dragging

    private var draggingSourceMasks: [Bool: NSDragOperation] = [true: .every, false: []]

    /// Configures the drag operations offered for rows (`AppKit.NSTableView.setDraggingSourceOperationMask(_:forLocal:)`).
    ///
    /// - Note: Pending in AtomicKit: the masks are kept; rows cannot be dragged yet.
    open func setDraggingSourceOperationMask(_ mask: NSDragOperation, forLocal isLocal: Bool) {
        AtomicKitPending.note("NSTableView.setDraggingSourceOperationMask(_:forLocal:)")
        draggingSourceMasks[isLocal] = mask
    }

    // MARK: Autosave

    func autosaveNameDidChange() {}

    // MARK: Selection

    /// The selected rows.
    var selectedIndexes = IndexSet()
    /// The row selected last, which `selectedRow` gives.
    var lastSelectedRow = -1
    /// Where a range selected with Shift starts.
    var selectionAnchor = -1

    /// The row selected last, or -1 (`AppKit.NSTableView.selectedRow`). When that row leaves the selection, the
    /// first one that stays is given.
    open var selectedRow: Int {
        if selectedIndexes.contains(lastSelectedRow) { return lastSelectedRow }
        return selectedIndexes.first ?? -1
    }

    /// The selected rows (`AppKit.NSTableView.selectedRowIndexes`).
    open var selectedRowIndexes: IndexSet { selectedIndexes }

    /// The number of selected rows (`AppKit.NSTableView.numberOfSelectedRows`).
    open var numberOfSelectedRows: Int { selectedIndexes.count }

    /// Whether a row is selected (`AppKit.NSTableView.isRowSelected(_:)`).
    open func isRowSelected(_ row: Int) -> Bool { selectedIndexes.contains(row) }

    /// Selects rows, in place of the selection or added to it (`AppKit.NSTableView.selectRowIndexes(_:byExtendingSelection:)`).
    /// Code may select several rows even when the user may not. When any index is not a row, nothing changes.
    open func selectRowIndexes(_ indexes: IndexSet, byExtendingSelection extend: Bool) {
        let count = numberOfRows
        if let first = indexes.first, let last = indexes.last, first < 0 || last >= count { return }
        let new = extend ? selectedIndexes.union(indexes) : indexes
        if let last = indexes.last {
            lastSelectedRow = last
            selectionAnchor = last
        }
        setSelection(new)
    }

    /// Takes a row out of the selection (`AppKit.NSTableView.deselectRow(_:)`).
    open func deselectRow(_ row: Int) {
        guard selectedIndexes.contains(row) else { return }
        var new = selectedIndexes
        new.remove(row)
        setSelection(new)
    }

    /// Selects no row (`AppKit.NSTableView.deselectAll(_:)`).
    open func deselectAll(_ sender: Any?) {
        setSelection([])
    }

    /// Selects every row, when several may be selected (`AppKit.NSTableView.selectAll(_:)`).
    open func selectAll(_ sender: Any?) {
        guard allowsMultipleSelection else { return }
        setSelection(IndexSet(integersIn: 0..<numberOfRows))
    }

    /// Changes the selection and tells about it once, if it changed.
    func setSelection(_ new: IndexSet, notifyingWhileChanging: Bool = false) {
        guard new != selectedIndexes else { return }
        selectedIndexes = new
        if !new.contains(lastSelectedRow) { lastSelectedRow = new.first ?? -1 }
        rowAppearanceDidChange()
        if notifyingWhileChanging { postSelectionIsChanging() }
        postSelectionDidChange()
    }

    /// Rows below `row` moved by `delta`: so does the selection, without a word, as AppKit does.
    func shiftSelection(startingAt row: Int, by delta: Int) {
        guard delta != 0 else { return }
        selectedIndexes.shift(startingAt: row, by: delta)
        if lastSelectedRow >= row { lastSelectedRow += delta }
        if selectionAnchor >= row { selectionAnchor += delta }
    }

    /// Rows in `range` are gone: they leave the selection, and those below move up. Returns whether any selected row
    /// was gone.
    func removeFromSelection(_ range: Range<Int>) -> Bool {
        let lost = !selectedIndexes.intersection(IndexSet(integersIn: range)).isEmpty
        let lastWasGone = range.contains(lastSelectedRow)
        selectedIndexes.remove(integersIn: range)
        selectedIndexes.shift(startingAt: range.upperBound, by: -range.count)
        if lastWasGone { lastSelectedRow = -1 } else if lastSelectedRow >= range.upperBound { lastSelectedRow -= range.count }
        if range.contains(selectionAnchor) { selectionAnchor = -1 } else if selectionAnchor >= range.upperBound { selectionAnchor -= range.count }
        if lost { rowAppearanceDidChange() }
        return lost
    }

    /// Tells that the selection changed: to the delegate, and to whoever listens (`tableViewSelectionDidChange`).
    func postSelectionDidChange() {
        let notification = Notification(name: NSTableView.selectionDidChangeNotification, object: self)
        delegate?.tableViewSelectionDidChange(notification)
        NotificationCenter.default.post(notification)
    }

    /// Tells that a click is changing the selection (`tableViewSelectionIsChanging`).
    func postSelectionIsChanging() {
        let notification = Notification(name: NSTableView.selectionIsChangingNotification, object: self)
        delegate?.tableViewSelectionIsChanging(notification)
        NotificationCenter.default.post(notification)
    }

    /// The selection or the focus changed: the row views that show are told.
    func rowAppearanceDidChange() {
        for (row, view) in rowViews { configure(view, forRow: row) }
    }

    // MARK: Focus

    /// Whether the table has the keyboard focus of its window.
    private var hasFocus = false

    /// Whether the selection shows in the accent color: the table has the focus of the key window.
    var isShowingFocus: Bool {
        guard let window else { return false }
        return window.isKeyWindow && (hasFocus || window.firstResponder === self)
    }

    open override func becomeFirstResponder() -> Bool {
        hasFocus = true
        rowAppearanceDidChange()
        return true
    }

    open override func resignFirstResponder() -> Bool {
        hasFocus = false
        rowAppearanceDidChange()
        return true
    }

    open override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        rowAppearanceDidChange()
    }
}

extension IndexSet {
    /// Moves the indexes from `start` on by `delta`.
    mutating func shift(startingAt start: Int, by delta: Int) {
        guard delta != 0, let last = self.last, last >= start else { return }
        let moving = IndexSet(self.filter { $0 >= start })
        subtract(moving)
        for index in moving where index + delta >= 0 { insert(index + delta) }
    }
}

/// The area above a table that displays column headers (`AppKit.NSTableHeaderView`).
///
/// - Note: Pending in AtomicKit: Provides the type accepted by the table header property; headers are not drawn.
open class NSTableHeaderView: NSView {
    /// Creates the view at the given frame.
    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    /// Creates a view with a zero frame.
    public convenience init() {
        self.init(frame: .zero)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSTableHeaderView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}
#endif
