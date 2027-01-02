#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// A table that groups rows into expandable branches (`AppKit.NSOutlineView`).
///
/// The rows are the items that show: the children of the root, and under each expanded item its own children. The
/// data source is asked for the children of an item when it expands, and only then; collapsing an item keeps in mind
/// which of its descendants were expanded, so that they open again with it, as on the Mac.
open class NSOutlineView: NSTableView {
    /// Posted before an item expands (`AppKit.NSOutlineView.itemWillExpandNotification`).
    public static let itemWillExpandNotification = Notification.Name("NSOutlineViewItemWillExpandNotification")
    /// Posted after an item expanded (`AppKit.NSOutlineView.itemDidExpandNotification`).
    public static let itemDidExpandNotification = Notification.Name("NSOutlineViewItemDidExpandNotification")
    /// Posted before an item collapses (`AppKit.NSOutlineView.itemWillCollapseNotification`).
    public static let itemWillCollapseNotification = Notification.Name("NSOutlineViewItemWillCollapseNotification")
    /// Posted after an item collapsed (`AppKit.NSOutlineView.itemDidCollapseNotification`).
    public static let itemDidCollapseNotification = Notification.Name("NSOutlineViewItemDidCollapseNotification")
    /// Posted after the selection changed (`AppKit.NSOutlineView.selectionDidChangeNotification`).
    open override class var selectionDidChangeNotification: Notification.Name { Notification.Name("NSOutlineViewSelectionDidChangeNotification") }
    /// Posted while a click changes the selection (`AppKit.NSOutlineView.selectionIsChangingNotification`).
    open override class var selectionIsChangingNotification: Notification.Name { Notification.Name("NSOutlineViewSelectionIsChangingNotification") }
    /// Posted when a column changes width (`AppKit.NSOutlineView.columnDidResizeNotification`).
    open override class var columnDidResizeNotification: Notification.Name { Notification.Name("NSOutlineViewColumnDidResizeNotification") }

    /// The delegate supplying outline presentation and selection callbacks (`AppKit.NSOutlineView.delegate`).
    @_nonoverride
    open var delegate: (any NSOutlineViewDelegate)? {
        get { delegateStorage as? any NSOutlineViewDelegate }
        set {
            delegateStorage = newValue
            delegateDidChange()
        }
    }

    /// The source of the hierarchical rows (`AppKit.NSOutlineView.dataSource`).
    @_nonoverride
    open var dataSource: (any NSOutlineViewDataSource)? {
        get { dataSourceStorage as? any NSOutlineViewDataSource }
        set {
            dataSourceStorage = newValue
            dataSourceDidChange()
        }
    }

    private var outlineDelegate: (any NSOutlineViewDelegate)? { delegateStorage as? any NSOutlineViewDelegate }
    private var outlineDataSource: (any NSOutlineViewDataSource)? { dataSourceStorage as? any NSOutlineViewDataSource }

    /// Whether the expanded items are saved in the user defaults under `autosaveName`, and opened again from there
    /// (`AppKit.NSOutlineView.autosaveExpandedItems`). The data source gives and resolves the saved values.
    open var autosaveExpandedItems: Bool = false {
        didSet {
            if autosaveExpandedItems, !oldValue { restoreExpandedItems() }
        }
    }

    /// The horizontal indent added for each level (`AppKit.NSOutlineView.indentationPerLevel`).
    open var indentationPerLevel: AtomicGraphics.CGFloat = 13 {
        didSet { if indentationPerLevel != oldValue { geometryDidChange() } }
    }

    /// Whether the disclosure triangle moves in with the level (`AppKit.NSOutlineView.indentationMarkerFollowsCell`).
    open var indentationMarkerFollowsCell: Bool = true {
        didSet { if indentationMarkerFollowsCell != oldValue { geometryDidChange() } }
    }

    /// Whether the outline column grows as deeper levels show (`AppKit.NSOutlineView.autoresizesOutlineColumn`).
    open var autoresizesOutlineColumn: Bool = true

    private weak var outlineColumnStorage: NSTableColumn?

    /// The column that shows the levels and the disclosure triangles: the first one, unless told
    /// (`AppKit.NSOutlineView.outlineTableColumn`).
    open var outlineTableColumn: NSTableColumn? {
        get { outlineColumnStorage ?? tableColumns.first }
        set {
            outlineColumnStorage = newValue
            geometryDidChange()
        }
    }

    /// Creates the outline at the given frame (`AppKit.NSOutlineView.init(frame:)`).
    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSOutlineView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func postColumnDidResize(_ column: NSTableColumn) {
        let notification = Notification(name: NSOutlineView.columnDidResizeNotification, object: self,
                                        userInfo: ["NSTableColumn": column])
        delegate?.outlineViewColumnDidResize(notification)
        NotificationCenter.default.post(notification)
    }

    // MARK: The tree

    /// What identifies an item: the object itself, or the value when it is not an object.
    enum ItemKey: Hashable {
        case object(ObjectIdentifier)
        case value(AnyHashable)
        case unique(Int)
    }

    private static var uniqueKeys = 0

    /// An item the outline knows, with what it learned of it.
    final class Node {
        let item: Any
        let key: ItemKey
        weak var parent: Node?
        /// Its index among the children of its parent.
        var index: Int
        /// Its depth: 0 for the children of the root.
        let level: Int
        /// Its children, once asked.
        var children: [Node] = []
        /// Whether the data source said it can expand; nil until asked.
        var expandable: Bool?
        /// Whether it shows expanded.
        var isExpanded = false
        /// Whether it opens again when its parent does: it was expanded when its parent collapsed.
        var remembersExpanded = false
        /// Whether it is a row.
        var isVisible = false
        /// Its row, when `isVisible` and the rows were counted since the last change.
        var row = -1

        init(item: Any, key: ItemKey, parent: Node?, index: Int, level: Int) {
            self.item = item
            self.key = key
            self.parent = parent
            self.index = index
            self.level = level
        }
    }

    /// The root, whose children are the top rows.
    private var root = Node(item: NSNull(), key: .unique(-1), parent: nil, index: 0, level: -1)
    /// The nodes the outline knows, by item.
    private var nodes: [ItemKey: Node] = [:]
    /// The rows, top to bottom.
    private var visibleNodes: [Node] = []
    /// Whether the rows were made since the last reload.
    private var rowsAreBuilt = false
    /// The rows from here on have to be counted again before their `row` is read.
    private var rowsCountedBelow = 0
    /// The items that open when they come in: those saved with `autosaveExpandedItems`.
    private var expandWhenLoaded: Set<ItemKey> = []
    /// The items that open again when their parent does, for the autosave.
    private var rememberedNodes: [ObjectIdentifier: Node] = [:]
    /// The deepest level shown so far, for `autoresizesOutlineColumn`.
    private var deepestLevelShown = 0

    static func key(for item: Any) -> ItemKey {
        let item = unwrapped(item) ?? item
        if type(of: item) is AnyClass { return .object(ObjectIdentifier(item as AnyObject)) }
        if let value = item as? AnyHashable { return .value(value) }
        uniqueKeys += 1
        return .unique(uniqueKeys)
    }

    /// The value inside an optional that came as `Any`, or nil when it is empty.
    private static func unwrapped(_ value: Any) -> Any? {
        let mirror = Mirror(reflecting: value)
        guard mirror.displayStyle == .optional else { return value }
        guard let inner = mirror.children.first?.value else { return nil }
        return unwrapped(inner)
    }

    /// The node of an item, when the outline knows it.
    private func node(for item: Any?) -> Node? {
        guard let item, let value = NSOutlineView.unwrapped(item) else { return nil }
        ensureRows()
        return nodes[NSOutlineView.key(for: value)]
    }

    private func parentItem(of node: Node) -> Any? { node === root ? nil : node.item }

    private func setRemembered(_ node: Node, _ value: Bool) {
        node.remembersExpanded = value
        if value { rememberedNodes[ObjectIdentifier(node)] = node } else { rememberedNodes[ObjectIdentifier(node)] = nil }
    }

    /// Asks the data source for the children of `node` again. The nodes of items it had already keep what they knew;
    /// those of items that are gone are forgotten.
    private func fetchChildren(of node: Node, count: Int? = nil) {
        let parent = parentItem(of: node)
        let total = max(0, count ?? (dataSource?.outlineView(self, numberOfChildrenOfItem: parent) ?? 0))
        var previous: [ItemKey: Node] = [:]
        for child in node.children { previous[child.key] = child }
        var children: [Node] = []
        children.reserveCapacity(total)
        for index in 0..<total {
            guard let item = dataSource?.outlineView(self, child: index, ofItem: parent) else { continue }
            let key = NSOutlineView.key(for: item)
            let child: Node
            if let known = previous.removeValue(forKey: key) {
                child = known
                child.index = children.count
            } else {
                child = Node(item: item, key: key, parent: node, index: children.count, level: node.level + 1)
                if expandWhenLoaded.remove(key) != nil { setRemembered(child, true) }
            }
            nodes[key] = child
            children.append(child)
        }
        for gone in previous.values { forget(gone) }
        node.children = children
    }

    /// Forgets a node and what lies under it.
    private func forget(_ node: Node) {
        if nodes[node.key] === node { nodes[node.key] = nil }
        rememberedNodes[ObjectIdentifier(node)] = nil
        node.isVisible = false
        for child in node.children { forget(child) }
        node.children = []
    }

    /// Whether the data source says `node` can expand; asked once.
    private func isExpandableNode(_ node: Node) -> Bool {
        if node === root { return true }
        if let expandable = node.expandable { return expandable }
        let expandable = dataSource?.outlineView(self, isItemExpandable: node.item) ?? false
        node.expandable = expandable
        return expandable
    }

    /// Makes the rows after a reload: the children of the root, and under those that stay expanded their own.
    private func ensureRows() {
        guard !rowsAreBuilt else { return }
        rowsAreBuilt = true
        fetchChildren(of: root)
        var rows: [Node] = []
        appendVisible(childrenOf: root, into: &rows, expandAll: false, notify: false)
        visibleNodes = rows
        rowsCountedBelow = 0
        rowCountCache = rows.count
        let deepest = rows.reduce(0) { max($0, $1.level) }
        if deepest > deepestLevelShown {
            let before = deepestLevelShown
            deepestLevelShown = deepest
            outlineColumnShowsDeeperLevels(by: deepest - before)
        }
    }

    /// Adds to `rows` the children of `node`, and under each one that opens its own, expanding those that remember
    /// they were expanded, or all of them with `expandAll`.
    private func appendVisible(childrenOf node: Node, into rows: inout [Node], expandAll: Bool, notify: Bool) {
        for child in node.children {
            child.isVisible = true
            rows.append(child)
            if expandAll || child.remembersExpanded || child.isExpanded {
                child.isExpanded = false
                if isExpandableNode(child), openNode(child, notify: notify) {
                    appendVisible(childrenOf: child, into: &rows, expandAll: expandAll, notify: notify)
                }
            }
        }
    }

    /// Marks `node` expanded and asks for its children, telling about it with `notify`, as AppKit does: will expand,
    /// the count, did expand, and then the children. Returns false when the delegate refuses.
    private func openNode(_ node: Node, notify: Bool) -> Bool {
        if notify, let delegate = outlineDelegate, !delegate.outlineView(self, shouldExpandItem: node.item) { return false }
        if notify { post(NSOutlineView.itemWillExpandNotification, item: node.item) }
        let count = dataSource?.outlineView(self, numberOfChildrenOfItem: node.item) ?? 0
        node.isExpanded = true
        setRemembered(node, true)
        if notify { post(NSOutlineView.itemDidExpandNotification, item: node.item) }
        fetchChildren(of: node, count: count)
        return true
    }

    /// The rows under `node` that show: its visible descendants.
    private func visibleDescendantCount(of row: Int) -> Int {
        let level = visibleNodes[row].level
        var end = row + 1
        while end < visibleNodes.count, visibleNodes[end].level > level { end += 1 }
        return end - row - 1
    }

    /// Counts the rows again from where they changed, so that `row` can be read.
    private func countRows(from start: Int) {
        var index = start
        while index < visibleNodes.count {
            visibleNodes[index].row = index
            index += 1
        }
        rowsCountedBelow = visibleNodes.count
    }

    /// The row of a node that shows.
    private func rowOf(_ node: Node) -> Int {
        guard node.isVisible else { return -1 }
        if rowsCountedBelow < visibleNodes.count { countRows(from: rowsCountedBelow) }
        return node.row
    }

    /// Rows came in at `row`: the table learns it, and the outline column grows for the deeper levels.
    private func insertRows(_ rows: [Node], at row: Int) {
        guard !rows.isEmpty else { return }
        let before = deepestLevelShown
        for node in rows { node.isVisible = true; deepestLevelShown = max(deepestLevelShown, node.level) }
        visibleNodes.insert(contentsOf: rows, at: row)
        rowsCountedBelow = min(rowsCountedBelow, row)
        rowsInserted(at: row, count: rows.count)
        if deepestLevelShown > before { outlineColumnShowsDeeperLevels(by: deepestLevelShown - before) }
        geometryDidChange()
    }

    /// Rows `range` went: the table learns it. Returns whether selected rows went.
    @discardableResult
    private func removeRows(_ range: Range<Int>) -> Bool {
        guard !range.isEmpty else { return false }
        for node in visibleNodes[range] { node.isVisible = false }
        visibleNodes.removeSubrange(range)
        rowsCountedBelow = min(rowsCountedBelow, range.lowerBound)
        let lost = rowsRemoved(range)
        geometryDidChange()
        return lost
    }

    private func outlineColumnShowsDeeperLevels(by levels: Int) {
        guard autoresizesOutlineColumn, effectiveStyle != .sourceList, let column = outlineTableColumn else { return }
        column.setWidthFromTable(column.width + AtomicGraphics.CGFloat(levels) * indentationPerLevel)
        geometryDidChange()
    }

    // MARK: Rows

    override func countRows() -> Int {
        ensureRows()
        return visibleNodes.count
    }

    /// Requeries the data source and shows the rows again (`AppKit.NSOutlineView.reloadData()`). The items that are
    /// still there keep their expansion; the selection goes, without a word, as on the Mac.
    open override func reloadData() {
        if rowsAreBuilt {
            removeAllRowViews()
            for node in visibleNodes { node.isVisible = false }
            visibleNodes = []
            rowsAreBuilt = false
        }
        super.reloadData()
    }

    /// The item at a row, or nil (`AppKit.NSOutlineView.item(atRow:)`).
    open func item(atRow row: Int) -> Any? {
        ensureRows()
        guard row >= 0, row < visibleNodes.count else { return nil }
        return visibleNodes[row].item
    }

    /// The row of an item, or -1 when it does not show (`AppKit.NSOutlineView.row(forItem:)`).
    open func row(forItem item: Any?) -> Int {
        guard let node = node(for: item) else { return -1 }
        return rowOf(node)
    }

    /// The depth of an item that shows: 0 at the top, or -1 (`AppKit.NSOutlineView.level(forItem:)`).
    open func level(forItem item: Any?) -> Int {
        guard let node = node(for: item), node.isVisible else { return -1 }
        return node.level
    }

    /// The depth of the item at a row, or -1 (`AppKit.NSOutlineView.level(forRow:)`).
    open func level(forRow row: Int) -> Int {
        ensureRows()
        guard row >= 0, row < visibleNodes.count else { return -1 }
        return visibleNodes[row].level
    }

    /// The parent of an item that shows; nil at the top (`AppKit.NSOutlineView.parent(forItem:)`).
    open func parent(forItem item: Any?) -> Any? {
        guard let node = node(for: item), node.isVisible, let parent = node.parent, parent !== root else { return nil }
        return parent.item
    }

    /// The index of an item among its siblings, or -1 (`AppKit.NSOutlineView.childIndex(forItem:)`).
    open func childIndex(forItem item: Any) -> Int {
        guard let node = node(for: item), node.isVisible else { return -1 }
        return node.index
    }

    /// The number of children the outline knows for an item (`AppKit.NSOutlineView.numberOfChildren(ofItem:)`).
    open func numberOfChildren(ofItem item: Any?) -> Int {
        guard let node = item == nil ? root : node(for: item) else { return 0 }
        ensureRows()
        return node.children.count
    }

    /// A child the outline knows of an item (`AppKit.NSOutlineView.child(_:ofItem:)`).
    open func child(_ index: Int, ofItem item: Any?) -> Any? {
        guard let node = item == nil ? root : node(for: item) else { return nil }
        ensureRows()
        guard index >= 0, index < node.children.count else { return nil }
        return node.children[index].item
    }

    /// Whether an item can expand, as the data source says (`AppKit.NSOutlineView.isExpandable(_:)`).
    open func isExpandable(_ item: Any?) -> Bool {
        guard let item else { return true }
        guard let node = node(for: item) else { return dataSource?.outlineView(self, isItemExpandable: item) ?? false }
        return isExpandableNode(node)
    }

    /// Whether the children of an item show (`AppKit.NSOutlineView.isItemExpanded(_:)`); the root always does.
    open func isItemExpanded(_ item: Any?) -> Bool {
        guard item != nil, NSOutlineView.unwrapped(item as Any) != nil else { return true }
        return node(for: item)?.isExpanded ?? false
    }

    // MARK: Expanding and collapsing

    /// Shows the children of an item (`AppKit.NSOutlineView.expandItem(_:)`).
    open func expandItem(_ item: Any?) {
        expandItem(item, expandChildren: false)
    }

    /// Shows the children of an item, and with `expandChildren` those of all its descendants
    /// (`AppKit.NSOutlineView.expandItem(_:expandChildren:)`). `nil` stands for the root, which always shows its
    /// children: with `expandChildren` every item opens, without it nothing changes, as in AppKit. An item that does
    /// not show, or cannot expand, stays as it is.
    open func expandItem(_ item: Any?, expandChildren: Bool) {
        ensureRows()
        if item == nil || NSOutlineView.unwrapped(item as Any) == nil {
            guard expandChildren else { return }
            for child in root.children { expand(child, children: true) }
        } else if let node = node(for: item) {
            expand(node, children: expandChildren)
        }
    }

    private func expand(_ node: Node, children: Bool) {
        guard node.isVisible, isExpandableNode(node) else { return }
        if node.isExpanded {
            guard children else { return }
            for child in node.children { expand(child, children: true) }
            return
        }
        guard openNode(node, notify: true) else { return }
        var rows: [Node] = []
        appendVisible(childrenOf: node, into: &rows, expandAll: children, notify: true)
        insertRows(rows, at: rowOf(node) + 1)
        saveExpandedItems()
    }

    /// Hides the children of an item (`AppKit.NSOutlineView.collapseItem(_:)`).
    open func collapseItem(_ item: Any?) {
        collapseItem(item, collapseChildren: false)
    }

    /// Hides the children of an item; with `collapseChildren` its descendants forget they were expanded
    /// (`AppKit.NSOutlineView.collapseItem(_:collapseChildren:)`). `nil` stands for the top items, taken from the
    /// bottom up, as AppKit does. A selected row that goes leaves the selection, and the outline tells twice.
    open func collapseItem(_ item: Any?, collapseChildren: Bool) {
        ensureRows()
        if item == nil || NSOutlineView.unwrapped(item as Any) == nil {
            for child in root.children.reversed() { collapse(child, children: collapseChildren) }
        } else if let node = node(for: item) {
            collapse(node, children: collapseChildren)
        }
    }

    private func collapse(_ node: Node, children: Bool) {
        defer { if children { forgetExpansion(under: node) } }
        guard node.isVisible, node.isExpanded else { return }
        if let delegate = outlineDelegate, !delegate.outlineView(self, shouldCollapseItem: node.item) { return }
        post(NSOutlineView.itemWillCollapseNotification, item: node.item)
        for child in node.children where child.isExpanded { announceCollapse(of: child) }
        let row = rowOf(node)
        let lost = removeRows((row + 1)..<(row + 1 + visibleDescendantCount(of: row)))
        node.isExpanded = false
        setRemembered(node, false)
        post(NSOutlineView.itemDidCollapseNotification, item: node.item)
        if lost {
            postSelectionDidChange()
            postSelectionDidChange()
        }
        saveExpandedItems()
    }

    /// A descendant that showed expanded collapses with its ancestor: it is told, and remembers it was expanded.
    private func announceCollapse(of node: Node) {
        post(NSOutlineView.itemWillCollapseNotification, item: node.item)
        for child in node.children where child.isExpanded { announceCollapse(of: child) }
        node.isExpanded = false
        post(NSOutlineView.itemDidCollapseNotification, item: node.item)
    }

    private func forgetExpansion(under node: Node) {
        for child in node.children {
            if !child.isExpanded { setRemembered(child, false) }
            forgetExpansion(under: child)
        }
    }

    private func post(_ name: Notification.Name, item: Any) {
        let notification = Notification(name: name, object: self, userInfo: ["NSObject": item])
        switch name {
        case NSOutlineView.itemWillExpandNotification: delegate?.outlineViewItemWillExpand(notification)
        case NSOutlineView.itemDidExpandNotification: delegate?.outlineViewItemDidExpand(notification)
        case NSOutlineView.itemWillCollapseNotification: delegate?.outlineViewItemWillCollapse(notification)
        case NSOutlineView.itemDidCollapseNotification: delegate?.outlineViewItemDidCollapse(notification)
        default: break
        }
        NotificationCenter.default.post(notification)
    }

    // MARK: Reloading, inserting and removing

    /// Asks again for an item, and with `reloadChildren` for its children
    /// (`AppKit.NSOutlineView.reloadItem(_:reloadChildren:)`). The selection follows the items that stay. `nil`
    /// with its children reloads everything, as `reloadData()` does.
    open func reloadItem(_ item: Any?, reloadChildren: Bool) {
        guard item != nil, NSOutlineView.unwrapped(item as Any) != nil else {
            if reloadChildren { reloadData() }
            return
        }
        guard let node = node(for: item) else { return }
        node.expandable = nil
        guard node.isVisible else {
            if reloadChildren, !node.isExpanded { node.children.forEach(forget); node.children = [] }
            return
        }
        let row = rowOf(node)
        reloadData(forRowIndexes: IndexSet(integer: row), columnIndexes: IndexSet(integersIn: 0..<max(1, numberOfColumns)))
        if reloadChildren, node.isExpanded {
            let selectedNodes = selectedIndexes.compactMap { $0 < visibleNodes.count ? visibleNodes[$0] : nil }
            let lastNode = selectedRow >= 0 && selectedRow < visibleNodes.count ? visibleNodes[selectedRow] : nil
            removeRows((row + 1)..<(row + 1 + visibleDescendantCount(of: row)))
            fetchChildren(of: node)
            var rows: [Node] = []
            appendVisible(childrenOf: node, into: &rows, expandAll: false, notify: false)
            insertRows(rows, at: row + 1)
            let kept = IndexSet(selectedNodes.map { rowOf($0) }.filter { $0 >= 0 })
            selectedIndexes = kept
            if let lastNode, rowOf(lastNode) >= 0 { lastSelectedRow = rowOf(lastNode) }
            rowAppearanceDidChange()
            if kept.count != selectedNodes.count { postSelectionDidChange() }
        } else if !isExpandableNode(node), node.isExpanded {
            collapse(node, children: false)
        }
        needsLayout = true
    }

    /// Asks again for an item (`AppKit.NSOutlineView.reloadItem(_:)`).
    open func reloadItem(_ item: Any?) {
        reloadItem(item, reloadChildren: false)
    }

    /// Takes children out of an item, as the data source already did (`AppKit.NSOutlineView.removeItems(at:inParent:withAnimation:)`).
    /// The data source is not asked; a selected row that goes leaves the selection, and the outline tells once.
    open func removeItems(at indexes: IndexSet, inParent parent: Any?, withAnimation animationOptions: NSTableView.AnimationOptions = []) {
        ensureRows()
        guard let parentNode = parent == nil ? root : node(for: parent) else { return }
        var lost = false
        for index in indexes.reversed() where index >= 0 && index < parentNode.children.count {
            let child = parentNode.children[index]
            if child.isVisible {
                let row = rowOf(child)
                if removeRows(row..<(row + 1 + visibleDescendantCount(of: row))) { lost = true }
            }
            parentNode.children.remove(at: index)
            forget(child)
        }
        for (index, child) in parentNode.children.enumerated() { child.index = index }
        if lost { postSelectionDidChange() }
    }

    /// Puts new children into an item, asking the data source for them (`AppKit.NSOutlineView.insertItems(at:inParent:withAnimation:)`).
    open func insertItems(at indexes: IndexSet, inParent parent: Any?, withAnimation animationOptions: NSTableView.AnimationOptions = []) {
        ensureRows()
        guard let parentNode = parent == nil ? root : node(for: parent) else { return }
        let parentItem = self.parentItem(of: parentNode)
        for index in indexes where index >= 0 && index <= parentNode.children.count {
            guard let item = dataSource?.outlineView(self, child: index, ofItem: parentItem) else { continue }
            let key = NSOutlineView.key(for: item)
            let child = Node(item: item, key: key, parent: parentNode, index: index, level: parentNode.level + 1)
            nodes[key] = child
            parentNode.children.insert(child, at: index)
            for (position, sibling) in parentNode.children.enumerated() { sibling.index = position }
            guard parentNode === root || (parentNode.isVisible && parentNode.isExpanded) else { continue }
            let row: Int
            if index > 0 {
                let previous = rowOf(parentNode.children[index - 1])
                row = previous + 1 + visibleDescendantCount(of: previous)
            } else {
                row = parentNode === root ? 0 : rowOf(parentNode) + 1
            }
            insertRows([child], at: row)
        }
    }

    // MARK: Geometry

    /// Where the disclosure triangle of a row is, or an empty rectangle when the row has none
    /// (`AppKit.NSOutlineView.frameOfOutlineCell(atRow:)`).
    open func frameOfOutlineCell(atRow row: Int) -> NSRect {
        ensureRows()
        guard row >= 0, row < visibleNodes.count, let column = outlineTableColumn,
              let index = tableColumns.firstIndex(where: { $0 === column }) else { return .zero }
        let node = visibleNodes[row]
        guard isExpandableNode(node), delegate?.outlineView(self, shouldShowOutlineCellForItem: node.item) ?? true else { return .zero }
        let columnRect = rect(ofColumn: index), rowRect = rect(ofRow: row)
        let indent = indentationMarkerFollowsCell ? AtomicGraphics.CGFloat(node.level) * indentationPerLevel : 0
        return NSRect(x: columnRect.minX + 2 + indent, y: rowRect.minY, width: effectiveStyle == .plain ? 12 : 13, height: rowRect.height)
    }

    /// The frame of a cell; in the outline column it starts after the indentation and the disclosure triangle
    /// (`AppKit.NSOutlineView.frameOfCell(atColumn:row:)`).
    open override func frameOfCell(atColumn column: Int, row: Int) -> NSRect {
        let frame = super.frameOfCell(atColumn: column, row: row)
        guard frame != .zero, let outlineColumn = outlineTableColumn, column < tableColumns.count,
              tableColumns[column] === outlineColumn else { return frame }
        let columnRect = rect(ofColumn: column)
        let indent = AtomicGraphics.CGFloat(level(forRow: row)) * indentationPerLevel
        let start = columnRect.minX + indent + (effectiveStyle == .plain ? 26 : 15)
        let end = columnRect.minX + outlineColumn.width + (effectiveStyle == .plain ? 8 : 6)
        return NSRect(x: start, y: frame.minY, width: max(0, end - start), height: frame.height)
    }

    // MARK: The delegate, by item

    override func delegateHeight(ofRow row: Int) -> AtomicGraphics.CGFloat {
        guard let delegate = outlineDelegate, let item = item(atRow: row) else { return rowHeight }
        return delegate.outlineView(self, heightOfRowByItem: item)
    }

    override func delegateView(for column: NSTableColumn?, row: Int) -> NSView? {
        guard let item = item(atRow: row) else { return nil }
        return delegate?.outlineView(self, viewFor: column, item: item)
    }

    override func delegateRowView(forRow row: Int) -> NSTableRowView? {
        guard let item = item(atRow: row) else { return nil }
        return delegate?.outlineView(self, rowViewForItem: item)
    }

    override func delegateDidAdd(_ rowView: NSTableRowView, forRow row: Int) {
        delegate?.outlineView(self, didAdd: rowView, forRow: row)
    }

    override func delegateDidRemove(_ rowView: NSTableRowView, forRow row: Int) {
        delegate?.outlineView(self, didRemove: rowView, forRow: row)
    }

    override func postSelectionDidChange() {
        let notification = Notification(name: NSOutlineView.selectionDidChangeNotification, object: self)
        delegate?.outlineViewSelectionDidChange(notification)
        NotificationCenter.default.post(notification)
    }

    override func postSelectionIsChanging() {
        let notification = Notification(name: NSOutlineView.selectionIsChangingNotification, object: self)
        delegate?.outlineViewSelectionIsChanging(notification)
        NotificationCenter.default.post(notification)
    }

    override func configure(_ rowView: NSTableRowView, forRow row: Int) {
        super.configure(rowView, forRow: row)
        let place = frameOfOutlineCell(atRow: row)
        if place == .zero {
            rowView.disclosure = .none
        } else {
            let inRow = NSRect(x: place.minX, y: place.minY - rowView.frame.minY, width: place.width, height: place.height)
            rowView.disclosure = visibleNodes[row].isExpanded ? .expanded(inRow) : .collapsed(inRow)
        }
    }

    // MARK: Autosave

    /// The key of the user defaults where the expanded items are saved, as AppKit names it.
    private var autosaveKey: String? {
        guard let autosaveName, !autosaveName.isEmpty else { return nil }
        return "NSOutlineView Items \(autosaveName)"
    }

    override func autosaveNameDidChange() {
        if autosaveExpandedItems { restoreExpandedItems() }
    }

    /// Saves the items that are expanded, or open again with their parents, under the autosave name.
    private func saveExpandedItems() {
        guard autosaveExpandedItems, let key = autosaveKey, let dataSource = outlineDataSource else { return }
        let saved = rememberedNodes.values.compactMap { dataSource.outlineView(self, persistentObjectForItem: $0.item) }
        UserDefaults.standard.set(saved, forKey: key)
    }

    /// Expands again the items saved under the autosave name, without telling, as AppKit does. Those that do not show
    /// yet open when their parents do.
    private func restoreExpandedItems() {
        guard let key = autosaveKey, let dataSource = outlineDataSource,
              let saved = UserDefaults.standard.array(forKey: key) else { return }
        ensureRows()
        var keys: [ItemKey] = []
        for object in saved {
            guard let item = dataSource.outlineView(self, itemForPersistentObject: object) else { continue }
            keys.append(NSOutlineView.key(for: item))
        }
        expandWhenLoaded.formUnion(keys)
        // In the saved order: an item whose parent is not open yet remembers it, and opens with its parent.
        for key in keys {
            guard let node = nodes[key] else { continue }
            expandWhenLoaded.remove(key)
            guard !node.isExpanded else { continue }
            setRemembered(node, true)
            guard node.isVisible, isExpandableNode(node), openNode(node, notify: false) else { continue }
            var rows: [Node] = []
            appendVisible(childrenOf: node, into: &rows, expandAll: false, notify: false)
            insertRows(rows, at: rowOf(node) + 1)
        }
    }

    // MARK: Dragging

    /// Sets the branch and child position used for a drop (`AppKit.NSOutlineView.setDropItem(_:dropChildIndex:)`).
    ///
    /// - Note: Pending in AtomicKit: Requires outline drag behavior.
    open func setDropItem(_ item: Any?, dropChildIndex index: Int) {
        AtomicKitPending.note("NSOutlineView.setDropItem(_:dropChildIndex:)")
    }

    // MARK: Input

    /// A click on a disclosure triangle opens or closes its item, with its descendants when Option is held, and
    /// leaves the selection as it is.
    override func clickedDisclosure(at point: NSPoint, modifiers: NSEventModifierFlags) -> Bool {
        let row = row(at: point)
        guard row >= 0 else { return false }
        let place = frameOfOutlineCell(atRow: row)
        guard place != .zero, place.insetBy(dx: -2, dy: 0).contains(point), let item = item(atRow: row) else { return false }
        let withChildren = modifiers.contains(.option)
        if isItemExpanded(item) {
            collapseItem(item, collapseChildren: withChildren)
        } else {
            expandItem(item, expandChildren: withChildren)
        }
        return true
    }

    /// The Right arrow expands the selected item, the Left one collapses it or goes to its parent; with Option, with
    /// their descendants. The other keys go to the table.
    open override func keyDown(with event: NSEvent) {
        let key = NSTableView.arrowKey(of: event)
        guard key == .left || key == .right, selectedRow >= 0, let item = item(atRow: selectedRow) else {
            return super.keyDown(with: event)
        }
        let withChildren = event.modifierFlags.contains(.option)
        if key == .right {
            if !isItemExpanded(item) || withChildren { expandItem(item, expandChildren: withChildren) }
        } else if isItemExpanded(item) {
            collapseItem(item, collapseChildren: withChildren)
        } else if let parent = parent(forItem: item) {
            let row = row(forItem: parent)
            lastSelectedRow = row
            selectionAnchor = row
            setSelection(IndexSet(integer: row), notifyingWhileChanging: true)
            scrollRowToVisible(row)
        }
    }
}

#endif
