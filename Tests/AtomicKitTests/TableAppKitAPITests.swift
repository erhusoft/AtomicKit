#if !canImport(AppKit)
import Foundation
import Testing
import AtomicGraphics
@testable import AtomicKitPortable
import AtomicKit

// AtomicKit's tables and outlines on Windows, checked against what AppKit does. Each test that mirrors one in
// `Tests/AtomicKitNativeMacTests/NativeMacTableTests.swift` runs the same code and expects the same values; only the
// helpers at the top differ. The tests at the end check what the Mac tests cannot: clicks, the wheel, and scale.

// MARK: Helpers of Windows

@MainActor private func keyEvent(_ code: UInt16, _ character: Int, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
    let text = String(Character(UnicodeScalar(character)!))
    return NSEvent(type: .keyDown, location: .zero, modifierFlags: flags, characters: text,
                   charactersIgnoringModifiers: text, keyCode: code)
}

private let NSUpArrowFunctionKey = 0xF700
private let NSDownArrowFunctionKey = 0xF701
private let NSLeftArrowFunctionKey = 0xF702
private let NSRightArrowFunctionKey = 0xF703

private let downKey = (UInt16(125), NSDownArrowFunctionKey)
private let upKey = (UInt16(126), NSUpArrowFunctionKey)
private let leftKey = (UInt16(123), NSLeftArrowFunctionKey)
private let rightKey = (UInt16(124), NSRightArrowFunctionKey)

/// A window without a screen that holds a scroll view, for clicks.
@MainActor private func clickWindow(_ scrollView: NSScrollView) -> NSWindow {
    let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 300, height: 300), styleMask: [.titled])
    window.backend = HeadlessWindowBackend()
    window.contentView = scrollView
    return window
}

/// Clicks a row as the user does: the window gets a mouse down and a mouse up where the row is.
@MainActor private func click(_ table: NSTableView, row: Int, x: Double = 150, count: Int = 1,
                              flags: NSEvent.ModifierFlags = []) {
    guard let window = table.window else { return }
    let rect = row >= 0 ? table.rect(ofRow: row) : NSRect(x: 0, y: table.frame.height - 5, width: 0, height: 0)
    click(window, at: table.convert(NSPoint(x: x, y: rect.midY), to: nil), count: count, flags: flags)
}

@MainActor private func click(_ window: NSWindow, at point: AtomicKitPortable.NSPoint, count: Int = 1, flags: NSEvent.ModifierFlags = []) {
    window.sendEvent(NSEvent(type: .leftMouseDown, location: point, modifierFlags: flags, clickCount: count))
    window.sendEvent(NSEvent(type: .leftMouseUp, location: point, modifierFlags: flags, clickCount: count))
}

@MainActor private func wireActions(_ table: NSTableView, to source: TreeSource) {
    NSApp.registerAction(Selector("single:"), on: source) { receiver, sender in receiver.single(sender) }
    NSApp.registerAction(Selector("double:"), on: source) { receiver, sender in receiver.double(sender) }
    table.target = source
    table.action = Selector("single:")
    table.doubleAction = Selector("double:")
}

// MARK: Shared test data

@MainActor private final class TreeItem: NSObject {
    let name: String
    var children: [TreeItem]
    init(_ name: String, _ children: [TreeItem] = []) {
        self.name = name
        self.children = children
    }
    override var description: String { name }
}

/// a [a1, a2 [a2x]], b, c [c1, c2]
@MainActor private func sampleTree() -> [TreeItem] {
    [TreeItem("a", [TreeItem("a1"), TreeItem("a2", [TreeItem("a2x")])]), TreeItem("b"),
     TreeItem("c", [TreeItem("c1"), TreeItem("c2")])]
}

@MainActor private final class TreeSource: NSObject, NSOutlineViewDataSource, NSOutlineViewDelegate {
    var roots: [TreeItem]
    var log: [String] = []
    var madeViews = 0
    var reusedViews = 0
    var addedRowViews = 0
    var removedRowViews = 0

    init(_ roots: [TreeItem]) { self.roots = roots }

    func find(_ name: String, in items: [TreeItem]? = nil) -> TreeItem? {
        for item in items ?? roots {
            if item.name == name { return item }
            if let found = find(name, in: item.children) { return found }
        }
        return nil
    }

    func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
        let node = item as? TreeItem
        log.append("count(\(node?.name ?? "nil"))")
        return node?.children.count ?? roots.count
    }

    func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
        (item as? TreeItem)?.children[index] ?? roots[index]
    }

    func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool {
        !((item as? TreeItem)?.children.isEmpty ?? true)
    }

    func outlineView(_ outlineView: NSOutlineView, persistentObjectForItem item: Any?) -> Any? {
        (item as? TreeItem)?.name
    }

    func outlineView(_ outlineView: NSOutlineView, itemForPersistentObject object: Any) -> Any? {
        (object as? String).flatMap { find($0) }
    }

    func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
        let identifier = NSUserInterfaceItemIdentifier("TreeCell")
        if let view = outlineView.makeView(withIdentifier: identifier, owner: self) as? NSTableCellView {
            reusedViews += 1
            view.textField?.stringValue = "\(item)"
            return view
        }
        madeViews += 1
        let view = NSTableCellView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))
        view.identifier = identifier
        let label = NSTextField(labelWithString: "\(item)")
        label.frame = NSRect(x: 0, y: 0, width: 80, height: 16)
        view.addSubview(label)
        view.textField = label
        return view
    }

    func outlineView(_ outlineView: NSOutlineView, didAdd rowView: NSTableRowView, forRow row: Int) {
        addedRowViews += 1
    }

    func outlineView(_ outlineView: NSOutlineView, didRemove rowView: NSTableRowView, forRow row: Int) {
        removedRowViews += 1
    }

    func outlineViewSelectionDidChange(_ notification: Notification) {
        let outline = notification.object as! NSOutlineView
        log.append("selected\(Array(outline.selectedRowIndexes)) clicked=\(outline.clickedRow)")
    }

    func outlineViewSelectionIsChanging(_ notification: Notification) { log.append("changing") }

    func outlineViewItemWillExpand(_ notification: Notification) { log.append("willExpand(\(name(notification)))") }
    func outlineViewItemDidExpand(_ notification: Notification) { log.append("didExpand(\(name(notification)))") }
    func outlineViewItemWillCollapse(_ notification: Notification) { log.append("willCollapse(\(name(notification)))") }
    func outlineViewItemDidCollapse(_ notification: Notification) { log.append("didCollapse(\(name(notification)))") }

    private func name(_ notification: Notification) -> String {
        "\(notification.userInfo?["NSObject"] ?? "?")"
    }

    func single(_ sender: Any?) {
        let table = sender as! NSTableView
        log.append("action clicked=\(table.clickedRow) column=\(table.clickedColumn)")
    }

    func double(_ sender: Any?) {
        let table = sender as! NSTableView
        log.append("double clicked=\(table.clickedRow)")
    }
}

@MainActor private final class ListSource: NSObject, NSTableViewDataSource, NSTableViewDelegate {
    var count: Int
    var log: [String] = []
    init(_ count: Int) { self.count = count }

    func numberOfRows(in tableView: NSTableView) -> Int { count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        NSTableCellView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        let table = notification.object as! NSTableView
        log.append("selected\(Array(table.selectedRowIndexes)) last=\(table.selectedRow)")
    }

    /// As the find navigator does: the heights follow the width of the column.
    func tableViewColumnDidResize(_ notification: Notification) {
        let table = notification.object as! NSTableView
        log.append("resized \(table.tableColumns[0].width)")
        table.noteHeightOfRows(withIndexesChanged: IndexSet(integersIn: 0..<table.numberOfRows))
    }
}

/// A list whose delegate gives the height of each row.
@MainActor private final class SizedListSource: NSObject, NSTableViewDataSource, NSTableViewDelegate {
    var heights: [CGFloat]
    var asked: [Int] = []
    init(_ heights: [CGFloat]) { self.heights = heights }

    func numberOfRows(in tableView: NSTableView) -> Int { heights.count }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        asked.append(row)
        return heights[row]
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        NSTableCellView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))
    }
}

@MainActor private func makeOutline(_ source: TreeSource, style: NSTableView.Style = .inset) -> NSOutlineView {
    let outline = NSOutlineView()
    outline.style = style
    outline.headerView = nil
    outline.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("Name")))
    outline.dataSource = source
    outline.delegate = source
    return outline
}

@MainActor private func makeScrollView(_ document: NSView, width: Double = 250, height: Double = 100) -> NSScrollView {
    let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: width, height: height))
    scrollView.documentView = document
    scrollView.layoutSubtreeIfNeeded()
    document.layoutSubtreeIfNeeded()
    return scrollView
}

@MainActor private func layout(_ scrollView: NSScrollView) {
    scrollView.layoutSubtreeIfNeeded()
    scrollView.documentView?.layoutSubtreeIfNeeded()
}

@MainActor private func rowViewCount(_ table: NSTableView) -> Int {
    table.subviews.filter { $0 is NSTableRowView }.count
}

@MainActor private func names(_ outline: NSOutlineView) -> [String] {
    (0..<outline.numberOfRows).map { "\(outline.item(atRow: $0)!)" }
}

// MARK: Tests

@MainActor
@Suite("TableAppKitAPI", .serialized)
struct TableAppKitAPITests {
    /// Mirrors `NativeMacTableTests.defaultsOfTablesColumnsAndScrollViews()`.
    @Test func defaultsOfTablesColumnsAndScrollViews() {
        let table = NSTableView()
        #expect(table.rowHeight == 24)
        #expect(table.intercellSpacing == NSSize(width: 17, height: 0))
        #expect(table.style == .automatic)
        #expect(table.effectiveStyle == .inset)
        #expect(table.allowsEmptySelection)
        #expect(!table.allowsMultipleSelection)
        #expect(table.columnAutoresizingStyle == .lastColumnOnlyAutoresizingStyle)
        #expect(table.selectedRow == -1)
        #expect(table.headerView != nil)
        // The source list style changes the highlight; only an outline takes a narrower spacing with it.
        table.style = .sourceList
        #expect(table.intercellSpacing == NSSize(width: 17, height: 0))
        #expect(table.selectionHighlightStyle == .sourceList)
        #expect(table.effectiveStyle == .sourceList)
        let sourceList = NSOutlineView()
        sourceList.style = .sourceList
        #expect(sourceList.intercellSpacing == NSSize(width: 3, height: 0))
        #expect(sourceList.selectionHighlightStyle == .sourceList)

        let outline = NSOutlineView()
        #expect(outline.indentationPerLevel == 13)
        #expect(outline.indentationMarkerFollowsCell)
        #expect(outline.autoresizesOutlineColumn)
        #expect(!outline.autosaveExpandedItems)
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("c"))
        #expect(column.width == 100)
        #expect(column.minWidth == 10)
        #expect(column.resizingMask == [.autoresizingMask, .userResizingMask])
        outline.addTableColumn(column)
        #expect(outline.outlineTableColumn === column)
        #expect(column.tableView === outline)

        let scrollView = NSScrollView()
        #expect(!scrollView.hasVerticalScroller)
        #expect(scrollView.verticalScroller == nil)
        scrollView.hasVerticalScroller = true
        #expect(scrollView.verticalScroller != nil)
        #expect(scrollView.drawsBackground)
        #expect(scrollView.verticalLineScroll == 10)
    }

    /// Mirrors `NativeMacTableTests.tableGeometryFollowsTheStyle()`.
    @Test func tableGeometryFollowsTheStyle() {
        // style, column x, column width, row 0 y, cell x
        let expected: [(NSTableView.Style, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (.inset, 10, 112, 10, 16), (.fullWidth, 0, 112, 0, 6), (.plain, 0, 117, 0, 8),
        ]
        for (style, columnX, columnWidth, rowY, cellX) in expected {
            let source = ListSource(3)
            let table = NSTableView()
            table.style = style
            table.headerView = nil
            table.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("c")))
            table.dataSource = source
            table.delegate = source
            table.tile()
            #expect(table.frame.height == rowY + 72, "\(style)")
            let column = table.rect(ofColumn: 0)
            #expect(column.minX == columnX, "\(style)")
            #expect(column.width == columnWidth, "\(style)")
            let row = table.rect(ofRow: 0)
            #expect(row.minY == rowY, "\(style)")
            #expect(row.height == 24, "\(style)")
            #expect(table.rect(ofRow: 2).minY == rowY + 48, "\(style)")
            let cell = table.frameOfCell(atColumn: 0, row: 0)
            #expect(cell.minX == cellX, "\(style)")
            #expect(cell.width == 100, "\(style)")
            #expect(table.row(at: NSPoint(x: 50, y: rowY + 30)) == 1, "\(style)")
        }
    }

    /// Mirrors `NativeMacTableTests.insetTablesLeaveMarginsOutsideTheRowsAndColumns()`.
    @Test func insetTablesLeaveMarginsOutsideTheRowsAndColumns() {
        let source = ListSource(3)
        let table = NSTableView()
        table.style = .inset
        table.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("c")))
        table.dataSource = source
        #expect(table.row(at: NSPoint(x: 50, y: 5)) == -1)
        #expect(table.row(at: NSPoint(x: 50, y: 15)) == 0)
        #expect(table.column(at: NSPoint(x: 5, y: 15)) == -1)
        #expect(table.column(at: NSPoint(x: 15, y: 15)) == 0)
        let rows = table.rows(in: NSRect(x: 0, y: 0, width: 132, height: 40))
        #expect(rows.location == 0)
        #expect(rows.length == 2)
        #expect(table.rect(ofRow: 7) == .zero)
    }

    /// Mirrors `NativeMacTableTests.outlineIndentsCellsAndDisclosuresByLevel()`.
    @Test func outlineIndentsCellsAndDisclosuresByLevel() {
        let source = TreeSource(sampleTree())
        let outline = makeOutline(source)
        let scrollView = makeScrollView(outline, height: 200)
        outline.expandItem(source.find("a"))
        outline.expandItem(source.find("a2"))
        layout(scrollView)
        #expect(names(outline) == ["a", "a1", "a2", "a2x", "b", "c"])
        let column = outline.tableColumns[0]
        // The outline column grows by one indentation for each deeper level that shows.
        #expect(column.width == 126)
        let columnX = outline.rect(ofColumn: 0).minX
        #expect(columnX == 10)
        #expect(outline.frameOfOutlineCell(atRow: 0) == NSRect(x: 12, y: 10, width: 13, height: 24))
        #expect(outline.frameOfOutlineCell(atRow: 2) == NSRect(x: 25, y: 58, width: 13, height: 24))
        #expect(outline.frameOfOutlineCell(atRow: 1) == .zero)
        for row in 0..<outline.numberOfRows {
            let level = CGFloat(outline.level(forRow: row))
            let cell = outline.frameOfCell(atColumn: 0, row: row)
            #expect(cell.minX == columnX + 15 + level * 13, "row \(row)")
            #expect(cell.maxX == columnX + column.width + 6, "row \(row)")
            let view = outline.view(atColumn: 0, row: row, makeIfNecessary: false)
            let rowView = outline.rowView(atRow: row, makeIfNecessary: false)
            #expect(view != nil, "row \(row)")
            #expect(view?.superview === rowView, "row \(row)")
            #expect(rowView?.superview === outline, "row \(row)")
            #expect(rowView?.frame == outline.rect(ofRow: row), "row \(row)")
            #expect(view?.frame.minX == cell.minX, "row \(row)")
            #expect(view?.frame.width == cell.width, "row \(row)")
            #expect((rowView?.view(atColumn: 0) as? NSView) === view, "row \(row)")
            if let view {
                #expect(outline.row(for: view) == row)
                #expect(outline.column(for: view) == 0)
            }
        }
    }

    /// Mirrors `NativeMacTableTests.expandingAndCollapsingTellsTheDelegateInAppKitsOrder()`.
    @Test func expandingAndCollapsingTellsTheDelegateInAppKitsOrder() {
        let source = TreeSource(sampleTree())
        let outline = makeOutline(source)
        let a = source.find("a")!, a2 = source.find("a2")!, b = source.find("b")!, c = source.find("c")!
        #expect(names(outline) == ["a", "b", "c"])
        source.log = []
        outline.expandItem(a)
        #expect(source.log == ["willExpand(a)", "count(a)", "didExpand(a)"])
        outline.expandItem(a2)
        source.log = []
        outline.collapseItem(a)
        #expect(source.log == ["willCollapse(a)", "willCollapse(a2)", "didCollapse(a2)", "didCollapse(a)"])
        #expect(!outline.isItemExpanded(a2))
        #expect(outline.row(forItem: a2) == -1)
        #expect(outline.level(forItem: a2) == -1)
        #expect(outline.parent(forItem: a2) == nil)
        #expect(outline.childIndex(forItem: a2) == -1)
        source.log = []
        // A descendant that was expanded opens again with its ancestor.
        outline.expandItem(a)
        #expect(source.log.filter { !$0.hasPrefix("count") } == ["willExpand(a)", "didExpand(a)", "willExpand(a2)", "didExpand(a2)"])
        #expect(names(outline) == ["a", "a1", "a2", "a2x", "b", "c"])
        #expect(outline.isItemExpanded(a2))
        #expect(outline.level(forItem: source.find("a2x")) == 2)
        #expect((outline.parent(forItem: source.find("a2x")) as? TreeItem) === a2)
        #expect(outline.childIndex(forItem: a2) == 1)
        #expect(outline.row(forItem: b) == 4)
        // Collapsing with the children makes them forget.
        outline.collapseItem(a, collapseChildren: true)
        outline.expandItem(a)
        #expect(names(outline) == ["a", "a1", "a2", "b", "c"])
        // A hidden item does not expand; a leaf neither.
        outline.collapseItem(a)
        source.log = []
        outline.expandItem(a2)
        outline.expandItem(b)
        #expect(source.log.isEmpty)
        outline.expandItem(a)
        #expect(!outline.isItemExpanded(a2))
        // Expanding nil changes nothing: the root is always expanded. Collapsing nil collapses the top items, from
        // the bottom up.
        source.log = []
        outline.expandItem(nil)
        #expect(source.log.isEmpty)
        outline.expandItem(c)
        source.log = []
        outline.collapseItem(nil)
        #expect(source.log == ["willCollapse(c)", "didCollapse(c)", "willCollapse(a)", "didCollapse(a)"])
        #expect(outline.isItemExpanded(nil))
        #expect(outline.level(forItem: nil) == -1)
        #expect(outline.row(forItem: nil) == -1)
        #expect(outline.isExpandable(c))
        #expect(!outline.isExpandable(b))
        // With the children, every level opens; nil opens everything.
        outline.expandItem(a, expandChildren: true)
        #expect(names(outline) == ["a", "a1", "a2", "a2x", "b", "c"])
        outline.collapseItem(nil, collapseChildren: true)
        outline.expandItem(nil, expandChildren: true)
        #expect(names(outline) == ["a", "a1", "a2", "a2x", "b", "c", "c1", "c2"])
    }

    /// Mirrors `NativeMacTableTests.tableSelectionFollowsAppKitsRules()`.
    @Test func tableSelectionFollowsAppKitsRules() {
        let source = ListSource(10)
        let table = NSTableView()
        table.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("c")))
        table.dataSource = source
        table.delegate = source
        table.selectRowIndexes([3, 5], byExtendingSelection: false)
        #expect(source.log == ["selected[3, 5] last=5"])
        table.selectRowIndexes([1], byExtendingSelection: true)
        #expect(table.selectedRow == 1)
        table.deselectRow(1)
        #expect(table.selectedRow == 3)
        source.log = []
        // An index out of range makes the whole call go; no change tells nothing.
        table.selectRowIndexes([2, 99], byExtendingSelection: false)
        table.selectRowIndexes([3, 5], byExtendingSelection: false)
        table.deselectRow(7)
        #expect(source.log.isEmpty)
        #expect(Array(table.selectedRowIndexes) == [3, 5])
        #expect(table.numberOfSelectedRows == 2)
        #expect(table.isRowSelected(5))
        source.log = []
        table.deselectAll(nil)
        #expect(source.log == ["selected[] last=-1"])
        // A table of views forgets the selection when it reloads, without a word.
        table.selectRowIndexes([1, 3], byExtendingSelection: false)
        source.log = []
        table.reloadData()
        #expect(table.selectedRowIndexes.isEmpty)
        #expect(table.selectedRow == -1)
        #expect(source.log.isEmpty)
    }

    /// Mirrors `NativeMacTableTests.outlineSelectionFollowsTheItems()`.
    @Test func outlineSelectionFollowsTheItems() {
        let source = TreeSource(sampleTree())
        let outline = makeOutline(source)
        let a = source.find("a")!, a2 = source.find("a2")!, b = source.find("b")!
        outline.expandItem(a)
        outline.selectRowIndexes([3], byExtendingSelection: false)
        #expect((outline.item(atRow: outline.selectedRow) as? TreeItem) === b)
        source.log = []
        // Expanding and collapsing above moves the selection without a word.
        outline.expandItem(a2)
        #expect(outline.selectedRow == 4)
        outline.collapseItem(a)
        #expect(outline.selectedRow == 1)
        #expect(source.log.filter { $0.hasPrefix("selected") }.isEmpty)
        // A selected row that collapses goes, and the outline tells twice.
        outline.expandItem(a)
        outline.selectRowIndexes([3, 4], byExtendingSelection: false)
        source.log = []
        outline.collapseItem(a)
        #expect(source.log.filter { $0.hasPrefix("selected") } == ["selected[1] clicked=-1", "selected[1] clicked=-1"])
        // reloadItem with its children keeps the selection on the items.
        outline.expandItem(a)
        outline.selectRowIndexes([outline.row(forItem: b)], byExtendingSelection: false)
        source.log = []
        outline.reloadItem(a, reloadChildren: true)
        #expect((outline.item(atRow: outline.selectedRow) as? TreeItem) === b)
        #expect(source.log.filter { $0.hasPrefix("selected") }.isEmpty)
        // Removing a selected row deselects it and tells once; the others move without a word.
        outline.selectRowIndexes([1, 4], byExtendingSelection: false)
        source.log = []
        a.children.remove(at: 0)
        outline.removeItems(at: [0], inParent: a, withAnimation: [])
        #expect(Array(outline.selectedRowIndexes) == [3])
        #expect(source.log.filter { $0.hasPrefix("selected") } == ["selected[3] clicked=-1"])
        // Inserting moves the selection without a word.
        source.log = []
        a.children.insert(TreeItem("a0"), at: 0)
        outline.insertItems(at: [0], inParent: a, withAnimation: [])
        #expect(Array(outline.selectedRowIndexes) == [4])
        #expect(names(outline) == ["a", "a0", "a2", "a2x", "b", "c"])
        #expect(source.log.filter { $0.hasPrefix("selected") }.isEmpty)
        // An outline forgets the selection when it reloads, without a word, and keeps the expansion.
        source.log = []
        outline.reloadData()
        #expect(outline.selectedRowIndexes.isEmpty)
        #expect(source.log.filter { $0.hasPrefix("selected") }.isEmpty)
        #expect(outline.isItemExpanded(a))
        #expect(names(outline) == ["a", "a0", "a2", "a2x", "b", "c"])
    }

    /// Mirrors `NativeMacTableTests.arrowKeysMoveTheSelectionAndOpenItems()`.
    @Test func arrowKeysMoveTheSelectionAndOpenItems() {
        let source = TreeSource(sampleTree())
        let outline = makeOutline(source, style: .fullWidth)
        let a = source.find("a")!
        outline.keyDown(with: keyEvent(downKey.0, downKey.1))
        #expect(Array(outline.selectedRowIndexes) == [0])
        outline.keyDown(with: keyEvent(rightKey.0, rightKey.1))
        #expect(outline.isItemExpanded(a))
        #expect(outline.selectedRow == 0)
        outline.keyDown(with: keyEvent(rightKey.0, rightKey.1))
        #expect(outline.selectedRow == 0)
        outline.keyDown(with: keyEvent(downKey.0, downKey.1))
        outline.keyDown(with: keyEvent(downKey.0, downKey.1))
        #expect(outline.selectedRow == 2)
        // Left on an item that does not show its children goes to the parent, then collapses it.
        outline.keyDown(with: keyEvent(leftKey.0, leftKey.1))
        #expect(outline.selectedRow == 0)
        outline.keyDown(with: keyEvent(leftKey.0, leftKey.1))
        #expect(!outline.isItemExpanded(a))
        outline.keyDown(with: keyEvent(leftKey.0, leftKey.1))
        #expect(outline.selectedRow == 0)
        outline.keyDown(with: keyEvent(upKey.0, upKey.1))
        #expect(outline.selectedRow == 0)
        // Option opens the descendants too.
        outline.keyDown(with: keyEvent(rightKey.0, rightKey.1, [.option]))
        #expect(names(outline) == ["a", "a1", "a2", "a2x", "b", "c"])
        outline.keyDown(with: keyEvent(leftKey.0, leftKey.1, [.option]))
        outline.keyDown(with: keyEvent(rightKey.0, rightKey.1))
        #expect(names(outline) == ["a", "a1", "a2", "b", "c"])
        // With none selected, Up goes to the last row.
        outline.deselectAll(nil)
        outline.keyDown(with: keyEvent(upKey.0, upKey.1))
        #expect(outline.selectedRow == outline.numberOfRows - 1)
        // Shift extends only when several may be selected; otherwise the selection moves as without it.
        outline.selectRowIndexes([0], byExtendingSelection: false)
        outline.keyDown(with: keyEvent(downKey.0, downKey.1, [.shift]))
        #expect(Array(outline.selectedRowIndexes) == [1])
        outline.allowsMultipleSelection = true
        outline.selectRowIndexes([0], byExtendingSelection: false)
        source.log = []
        outline.keyDown(with: keyEvent(downKey.0, downKey.1, [.shift]))
        outline.keyDown(with: keyEvent(downKey.0, downKey.1, [.shift]))
        #expect(Array(outline.selectedRowIndexes) == [0, 1, 2])
        #expect(outline.selectedRow == 2)
        outline.keyDown(with: keyEvent(upKey.0, upKey.1, [.shift]))
        #expect(Array(outline.selectedRowIndexes) == [0, 1])
        #expect(outline.selectedRow == 1)
        // The keys tell while the selection changes, then that it changed.
        source.log = []
        outline.keyDown(with: keyEvent(downKey.0, downKey.1))
        #expect(Array(outline.selectedRowIndexes) == [2])
        #expect(source.log == ["changing", "selected[2] clicked=-1"])
    }

    /// Mirrors `NativeMacTableTests.expandedItemsAreSavedAndRestored()`.
    @Test func expandedItemsAreSavedAndRestored() {
        let name = "AtomicKitTests-\(UUID().uuidString)"
        let key = "NSOutlineView Items \(name)"
        defer { UserDefaults.standard.removeObject(forKey: key) }
        let source = TreeSource(sampleTree())
        let outline = makeOutline(source)
        outline.autosaveExpandedItems = true
        outline.autosaveName = name
        outline.expandItem(source.find("a"))
        #expect(UserDefaults.standard.array(forKey: key) as? [String] == ["a"])
        outline.expandItem(source.find("a2"))
        #expect(Set(UserDefaults.standard.array(forKey: key) as? [String] ?? []) == ["a", "a2"])
        // A collapsed ancestor keeps its expanded descendants saved.
        outline.collapseItem(source.find("a"))
        #expect(UserDefaults.standard.array(forKey: key) as? [String] == ["a2"])

        UserDefaults.standard.set(["a", "a2"], forKey: key)
        let restoredSource = TreeSource(sampleTree())
        let restored = makeOutline(restoredSource)
        restoredSource.log = []
        restored.autosaveName = name
        restored.autosaveExpandedItems = true
        #expect(names(restored) == ["a", "a1", "a2", "a2x", "b", "c"])
        #expect(restoredSource.log.filter { $0.contains("xpand") }.isEmpty)
    }

    /// Mirrors `NativeMacTableTests.onlyTheVisibleRowsHaveViewsAndTheyAreReused()`.
    @Test func onlyTheVisibleRowsHaveViewsAndTheyAreReused() {
        let source = TreeSource((0..<200).map { TreeItem("item \($0)") })
        let outline = makeOutline(source)
        let scrollView = makeScrollView(outline, height: 100)
        #expect(rowViewCount(outline) == 4)
        #expect(source.madeViews == 4)
        #expect(source.addedRowViews == 4)
        outline.scrollRowToVisible(199)
        layout(scrollView)
        #expect(scrollView.contentView.bounds.minY == 4710)
        #expect(rowViewCount(outline) == 5)
        #expect(outline.rowView(atRow: 0, makeIfNecessary: false) == nil)
        #expect(outline.rowView(atRow: 199, makeIfNecessary: false) != nil)
        #expect(source.removedRowViews == 4)
        #expect(source.madeViews + source.reusedViews == 9)
        #expect(source.reusedViews >= 1)
    }

    /// Mirrors `NativeMacTableTests.scrollingToRowsMovesTheClipViewAsLittleAsNeeded()`.
    @Test func scrollingToRowsMovesTheClipViewAsLittleAsNeeded() {
        let source = ListSource(100)
        let table = NSTableView()
        table.headerView = nil
        table.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("c")))
        table.dataSource = source
        table.delegate = source
        let scrollView = makeScrollView(table, width: 200, height: 100)
        let clip = scrollView.contentView
        table.scrollRowToVisible(50)
        #expect(clip.bounds.minY == 1134)
        table.scrollRowToVisible(50)
        #expect(clip.bounds.minY == 1134)
        table.scrollRowToVisible(48)
        #expect(clip.bounds.minY == 1134)
        table.scrollRowToVisible(10)
        #expect(clip.bounds.minY == 250)
        table.scroll(NSPoint(x: 0, y: 5000))
        // The inset style leaves its margin above the rows only.
        #expect(table.frame.height == 2410)
        #expect(clip.bounds.minY == 2310)
        #expect(table.rows(in: table.visibleRect).location == 95)
    }

    /// Mirrors `NativeMacTableTests.contentInsetsMoveTheDocumentDown()`.
    @Test func contentInsetsMoveTheDocumentDown() {
        let source = ListSource(2)
        let table = NSTableView()
        table.headerView = nil
        table.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("c")))
        table.dataSource = source
        table.delegate = source
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
        scrollView.contentView.automaticallyAdjustsContentInsets = false
        scrollView.contentView.contentInsets = NSEdgeInsets(top: 10, left: 0, bottom: 0, right: 0)
        scrollView.documentView = table
        layout(scrollView)
        #expect(scrollView.contentView.bounds.minY == -10)
        #expect(table.frame.height == 90)
        #expect(table.frame.width == 200)
    }

    /// Mirrors `NativeMacTableTests.rowHeightsAreAskedOnceAndAgainOnlyWhereNoted()`.
    @Test func rowHeightsAreAskedOnceAndAgainOnlyWhereNoted() {
        let source = SizedListSource([20, 30, 40, 50])
        let table = NSTableView()
        table.style = .fullWidth
        table.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("c")))
        table.dataSource = source
        table.delegate = source
        #expect(table.rect(ofRow: 3).minY == 90)
        #expect(Set(source.asked) == [0, 1, 2, 3])
        source.asked = []
        source.heights[1] = 10
        #expect(table.rect(ofRow: 3).minY == 90)
        table.noteHeightOfRows(withIndexesChanged: [1])
        #expect(source.asked == [1])
        #expect(table.rect(ofRow: 3).minY == 70)
        #expect(table.rect(ofRow: 1).height == 10)
        // Hidden rows keep their index and take no room.
        table.hideRows(at: [1], withAnimation: [])
        #expect(table.numberOfRows == 4)
        #expect(table.rect(ofRow: 1).height == 0)
        #expect(table.rect(ofRow: 2).minY == 20)
        table.unhideRows(at: [1], withAnimation: [])
        #expect(table.rect(ofRow: 2).minY == 30)
    }

    /// Mirrors `NativeMacTableTests.columnsFollowTheWidthOfTheScrollView()`.
    @Test func columnsFollowTheWidthOfTheScrollView() {
        for (style, filled) in [(NSTableView.Style.inset, CGFloat(218)), (.fullWidth, 238), (.plain, 233)] {
            let source = ListSource(3)
            let table = NSTableView()
            table.style = style
            table.headerView = nil
            table.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("c")))
            table.dataSource = source
            table.delegate = source
            let scrollView = NSScrollView(frame: .zero)
            scrollView.documentView = table
            layout(scrollView)
            scrollView.frame = NSRect(x: 0, y: 0, width: 250, height: 100)
            layout(scrollView)
            #expect(table.tableColumns[0].width == filled, "\(style)")
            #expect(table.frame.width == 250, "\(style)")
            #expect(source.log == ["resized \(filled)"], "\(style)")
            scrollView.frame = NSRect(x: 0, y: 0, width: 100, height: 100)
            layout(scrollView)
            #expect(table.tableColumns[0].width == filled - 150, "\(style)")
            #expect(source.log == ["resized \(filled)", "resized \(filled - 150)"], "\(style)")
        }
    }

    /// Mirrors `NativeMacTableTests.rowViewsKnowTheSelectionAroundThem()`.
    @Test func rowViewsKnowTheSelectionAroundThem() {
        let source = TreeSource((0..<5).map { TreeItem("item \($0)") })
        let outline = makeOutline(source)
        let scrollView = makeScrollView(outline, height: 200)
        outline.allowsMultipleSelection = true
        outline.selectRowIndexes([1, 2], byExtendingSelection: false)
        layout(scrollView)
        let first = outline.rowView(atRow: 1, makeIfNecessary: false)!
        let second = outline.rowView(atRow: 2, makeIfNecessary: false)!
        #expect(first.isSelected && second.isSelected)
        #expect(!first.isPreviousRowSelected && first.isNextRowSelected)
        #expect(second.isPreviousRowSelected && !second.isNextRowSelected)
        #expect(!first.isEmphasized)
        #expect((first.view(atColumn: 0) as? NSTableCellView)?.backgroundStyle == .normal)
        #expect(outline.rowView(atRow: 0, makeIfNecessary: false)?.isSelected == false)
    }

    // MARK: What the Mac tests cannot check

    /// A Command-click as measured by hand on the Mac (see the note at the top of `NativeMacTableTests`): the table
    /// tells while the selection changes, then that it changed with no clicked row yet, then sends the action with
    /// the clicked row; afterwards there is no clicked row. The other clicks follow AppKit's documented rules.
    @Test func clicksSelectRowsAndSendTheActions() {
        let source = TreeSource(sampleTree())
        let outline = makeOutline(source, style: .fullWidth)
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 300, height: 300))
        scrollView.documentView = outline
        let window = clickWindow(scrollView)
        defer { window.close() }
        wireActions(outline, to: source)
        outline.allowsMultipleSelection = true
        layout(scrollView)
        source.log = []
        click(outline, row: 1, flags: [.command])
        #expect(source.log == ["changing", "selected[1] clicked=-1", "action clicked=1 column=-1"])
        #expect(outline.clickedRow == -1)
        #expect(window.firstResponder === outline)
        // A plain click on the label of a cell selects its row alone.
        source.log = []
        click(outline, row: 2, x: 30)
        #expect(Array(outline.selectedRowIndexes) == [2])
        #expect(source.log.last == "action clicked=2 column=0")
        // Clicking the selected row again only sends the action.
        source.log = []
        click(outline, row: 2, x: 30)
        #expect(source.log == ["action clicked=2 column=0"])
        // A double click sends the double action.
        source.log = []
        click(outline, row: 2, x: 30, count: 2)
        #expect(source.log == ["double clicked=2"])
        // Command adds and takes away, Shift selects from the anchor.
        click(outline, row: 0, x: 30, flags: [.command])
        #expect(Array(outline.selectedRowIndexes) == [0, 2])
        click(outline, row: 2, x: 30, flags: [.command])
        #expect(Array(outline.selectedRowIndexes) == [0])
        click(outline, row: 2, x: 30, flags: [.shift])
        #expect(Array(outline.selectedRowIndexes) == [0, 1, 2])
        #expect(outline.selectedRow == 2)
        // A click below the rows selects none.
        click(window, at: outline.convert(NSPoint(x: 30, y: 250), to: nil))
        #expect(outline.selectedRowIndexes.isEmpty)
        // A click on a disclosure triangle opens its item and leaves the selection.
        outline.selectRowIndexes([2], byExtendingSelection: false)
        click(outline, row: 0, x: 8)
        #expect(outline.isItemExpanded(source.find("a")))
        #expect((outline.item(atRow: outline.selectedRow) as? TreeItem)?.name == "c")
        click(outline, row: 0, x: 8)
        #expect(!outline.isItemExpanded(source.find("a")))
    }

    /// A notch of the wheel scrolls four lines of ten points, within the document, as a Mac mouse wheel does; the
    /// window hands the wheel to the scroll view under the pointer.
    @Test func theWheelScrollsTheScrollViewUnderThePointer() {
        let source = ListSource(100)
        let table = NSTableView()
        table.headerView = nil
        table.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("c")))
        table.dataSource = source
        table.delegate = source
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
        scrollView.documentView = table
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 300))
        container.addSubview(scrollView)
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 300, height: 300), styleMask: [.titled])
        window.backend = HeadlessWindowBackend()
        window.contentView = container
        defer { window.close() }
        layout(scrollView)
        let inside = scrollView.convert(NSPoint(x: 50, y: 50), to: nil)
        window.sendEvent(NSEvent(type: .scrollWheel, location: inside, deltaY: -1))
        #expect(scrollView.contentView.bounds.minY == 40)
        window.sendEvent(NSEvent(type: .scrollWheel, location: inside, deltaY: 3))
        #expect(scrollView.contentView.bounds.minY == 0)
        window.sendEvent(NSEvent(type: .scrollWheel, location: inside, deltaY: -100))
        #expect(scrollView.contentView.bounds.minY == 2310)
        // The rows that show now have views, drawn or laid out.
        layout(scrollView)
        #expect(table.rowView(atRow: 99, makeIfNecessary: false) != nil)
        #expect(table.rowView(atRow: 0, makeIfNecessary: false) == nil)
    }

    /// A project of 10,000 files: the outline asks only what it shows, keeps views for the visible rows only, and
    /// expands, scrolls, selects and reloads within budgets measured on the Windows VM (with room to spare).
    @Test func tenThousandItemsStayLazyAndFast() {
        let roots = (0..<100).map { folder in
            TreeItem("folder \(folder)", (0..<99).map { TreeItem("file \(folder).\($0)") })
        }
        let source = TreeSource(roots)
        let outline = makeOutline(source)
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 250, height: 600))
        scrollView.documentView = outline
        layout(scrollView)
        let clock = ContinuousClock()
        let visibleRows = 600 / 24 + 2

        let open = clock.measure {
            outline.expandItem(nil, expandChildren: true)
            layout(scrollView)
        }
        #expect(outline.numberOfRows == 10_000)
        #expect(source.log.filter { $0.hasPrefix("count") }.count <= 102)

        let scroll = clock.measure {
            outline.scrollRowToVisible(outline.numberOfRows - 1)
            layout(scrollView)
            outline.selectRowIndexes([outline.numberOfRows - 1], byExtendingSelection: false)
            outline.keyDown(with: keyEvent(upKey.0, upKey.1))
            layout(scrollView)
        }
        #expect(outline.selectedRow == 9_998)
        #expect(rowViewCount(outline) <= visibleRows)
        #expect(source.madeViews <= 2 * visibleRows)

        // Scrolling through the whole outline a page at a time reuses the views.
        let pages = clock.measure {
            var y = 0.0
            while y < outline.frame.height {
                scrollView.contentView.scroll(to: NSPoint(x: 0, y: y))
                layout(scrollView)
                y += 600
            }
        }
        #expect(rowViewCount(outline) <= visibleRows)
        #expect(source.madeViews <= 2 * visibleRows)

        // Collapsing and expanding a folder, and reloading one, touch only its rows.
        let middle = roots[50]
        source.log = []
        let toggle = clock.measure {
            outline.collapseItem(middle)
            outline.expandItem(middle)
            outline.reloadItem(middle, reloadChildren: true)
            layout(scrollView)
        }
        #expect(outline.numberOfRows == 10_000)
        #expect(outline.selectedRow == 9_998)
        #expect(source.log.filter { $0.hasPrefix("count") } == ["count(folder 50)", "count(folder 50)"])

        print("10,000 items: open \(open), scroll \(scroll), pages \(pages), toggle \(toggle)")
        // Measured in a debug build on the VM: open 0.026 s, scroll 0.001 s, 400 pages 0.42 s, toggle 0.001 s.
        #expect(open < .milliseconds(500))
        #expect(scroll < .milliseconds(100))
        #expect(pages < .seconds(4))
        #expect(toggle < .milliseconds(100))
    }

    /// With heights by item, as the find navigator gives them, the outline asks every height once, as AppKit does,
    /// and afterwards only those of the rows that come in or are noted.
    @Test func tenThousandItemsWithHeightsAskOnlyWhatChanged() {
        final class SizedTree: NSObject, NSOutlineViewDataSource, NSOutlineViewDelegate {
            let roots: [TreeItem]
            var heightsAsked = 0
            init(_ roots: [TreeItem]) { self.roots = roots }
            func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
                (item as? TreeItem)?.children.count ?? roots.count
            }
            func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
                (item as? TreeItem)?.children[index] ?? roots[index]
            }
            func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool {
                !((item as? TreeItem)?.children.isEmpty ?? true)
            }
            func outlineView(_ outlineView: NSOutlineView, heightOfRowByItem item: Any) -> CGFloat {
                heightsAsked += 1
                return (item as? TreeItem)?.children.isEmpty == false ? 30 : 20
            }
            func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
                NSTableCellView(frame: .zero)
            }
        }
        let roots = (0..<100).map { folder in
            TreeItem("folder \(folder)", (0..<99).map { TreeItem("file \(folder).\($0)") })
        }
        let source = SizedTree(roots)
        let outline = NSOutlineView()
        outline.style = .fullWidth
        outline.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("Name")))
        outline.dataSource = source
        outline.delegate = source
        let scrollView = makeScrollView(outline, height: 600)
        outline.expandItem(nil, expandChildren: true)
        layout(scrollView)
        #expect(outline.frame.height == CGFloat(100 * 30 + 9_900 * 20))
        #expect(source.heightsAsked <= 10_100 + 100)
        source.heightsAsked = 0
        outline.collapseItem(roots[50])
        outline.expandItem(roots[50])
        layout(scrollView)
        #expect(source.heightsAsked <= 99 + 1)
        #expect(outline.rect(ofRow: 9_999).maxY == CGFloat(100 * 30 + 9_900 * 20))
        source.heightsAsked = 0
        outline.noteHeightOfRows(withIndexesChanged: [5_000])
        #expect(source.heightsAsked == 1)
    }

    /// The selection is drawn as macOS 15 draws it, in the colors measured there: in the inset style a rounded
    /// rectangle 10 points in from the sides, blue while the outline has the focus of the key window, gray otherwise.
    @Test func theSelectionIsDrawnAsOnTheMac() {
        let source = TreeSource(sampleTree())
        let outline = makeOutline(source)
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 250, height: 150))
        scrollView.documentView = outline
        let window = clickWindow(scrollView)
        defer { window.close() }
        scrollView.frame = NSRect(x: 0, y: 0, width: 250, height: 150)
        layout(scrollView)
        #expect(outline.frame.width == 250)
        outline.selectRowIndexes([1], byExtendingSelection: false)
        func pixel(_ x: Int, _ y: Int, key: Bool) -> [Int] {
            window.isKeyWindow = key
            window.makeFirstResponder(outline)
            let target = SoftwarePixelBufferRenderTarget(width: 250, height: 150)
            target.beginDraw()
            target.clear(color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))
            scrollView.display(NSRect(x: 0, y: 0, width: 250, height: 150), in: target)
            _ = target.endDraw()
            let value = target.pixels[y * target.width + x]
            return [Int((value >> 16) & 0xFF), Int((value >> 8) & 0xFF), Int(value & 0xFF)]
        }
        func near(_ value: [Int], _ expected: [Int]) -> Bool { zip(value, expected).allSatisfy { abs($0 - $1) <= 1 } }
        // Row 1 spans 34 to 58 from the top.
        #expect(near(pixel(125, 46, key: true), [53, 122, 225]))
        #expect(near(pixel(125, 46, key: false), [227, 227, 227]))
        #expect(!near(pixel(5, 46, key: true), [53, 122, 225]))
        #expect(!near(pixel(245, 46, key: true), [53, 122, 225]))
        #expect(!near(pixel(10, 34, key: true), [53, 122, 225]))
        #expect(!near(pixel(125, 22, key: true), [53, 122, 225]))
        let row = outline.rowView(atRow: 1, makeIfNecessary: false)
        #expect(row?.isEmphasized == true)
        #expect((row?.view(atColumn: 0) as? NSTableCellView)?.backgroundStyle == .emphasized)
    }

}
#endif
