#if canImport(AppKit)
import AppKit
import Foundation
import Testing

// What AppKit does with a click of the right button, or with Control, over a table, measured on macOS 15.
// `Tests/AtomicKitTests/RightClickAppKitAPITests.swift` runs the same checks against AtomicKit on Windows; only the
// helpers at the top differ. Here a menu that opens is closed by a timer of the menu's tracking loop.

// MARK: Helpers of the Mac

/// A window on the screen holding a table of three rows in a scroll view, the first row selected.
@MainActor func rightClickTable(_ source: RightClickSource) -> LoggingTable {
    let window = NSWindow(contentRect: NSRect(x: 200, y: 200, width: 300, height: 200), styleMask: [.titled],
                          backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 300, height: 200))
    let table = LoggingTable(frame: scrollView.bounds)
    let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("c"))
    column.width = 260
    table.addTableColumn(column)
    table.headerView = nil
    table.dataSource = source
    table.delegate = source
    table.log = source
    source.table = table
    scrollView.documentView = table
    window.contentView = scrollView
    window.orderFrontRegardless()
    table.reloadData()
    scrollView.layoutSubtreeIfNeeded()
    table.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
    source.entries = []
    return table
}

/// A point in the table's coordinates, as its window gets it.
@MainActor func windowPoint(_ table: NSTableView, _ point: NSPoint) -> NSPoint {
    table.convert(point, to: nil)
}

/// The middle of a row, or a point below the rows for -1.
@MainActor func pointOfRow(_ table: NSTableView, _ row: Int) -> NSPoint {
    guard row >= 0 else { return NSPoint(x: 50, y: table.rect(ofRow: table.numberOfRows - 1).maxY + 30) }
    let rect = table.rect(ofRow: row)
    return NSPoint(x: 50, y: rect.midY)
}

/// A mouse event at a point in the table's coordinates, as the window hands it to the table.
@MainActor func mouseEvent(_ type: NSEvent.EventType, _ table: NSTableView, row: Int,
                           flags: NSEvent.ModifierFlags = []) -> NSEvent {
    NSEvent.mouseEvent(with: type, location: windowPoint(table, pointOfRow(table, row)), modifierFlags: flags,
                       timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: table.window!.windowNumber,
                       context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
}

/// Closes a menu that opened, from a timer of the menu's tracking loop.
@MainActor func closeSoon(_ menu: NSMenu, source: RightClickSource) {
    let timer = Timer(timeInterval: 0.1, repeats: true) { _ in
        MainActor.assumeIsolated { menu.cancelTrackingWithoutAnimation() }
    }
    source.timers.append(timer)
    RunLoop.current.add(timer, forMode: .common)
    RunLoop.current.add(timer, forMode: .eventTracking)
}

@MainActor func stopClosing(_ source: RightClickSource) {
    source.timers.forEach { $0.invalidate() }
    source.timers = []
}

// MARK: Shared test data

/// A table that writes down what it is asked, with its clicked row at that moment.
@MainActor final class LoggingTable: NSTableView {
    weak var log: RightClickSource?

    override func rightMouseDown(with event: NSEvent) {
        log?.entries.append("rightMouseDown")
        super.rightMouseDown(with: event)
    }

    override func mouseDown(with event: NSEvent) {
        log?.entries.append("mouseDown")
        super.mouseDown(with: event)
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = super.menu(for: event)
        let kind = event.type == .leftMouseDown ? "left" : "right"
        log?.entries.append("menu(for:) \(kind) row \(clickedRow) column \(clickedColumn)")
        return menu
    }

    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        log?.entries.append("willOpenMenu row \(clickedRow)")
        super.willOpenMenu(menu, with: event)
    }

    override func didCloseMenu(_ menu: NSMenu, with event: NSEvent?) {
        log?.entries.append("didCloseMenu row \(clickedRow)")
        super.didCloseMenu(menu, with: event)
    }
}

/// A cell view that writes down when it hears a click of the right button or is asked for its menu.
@MainActor final class LoggingCellView: NSTableCellView {
    weak var log: RightClickSource?

    override func rightMouseDown(with event: NSEvent) {
        log?.entries.append("cell.rightMouseDown")
        super.rightMouseDown(with: event)
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        log?.entries.append("cell.menu(for:)")
        return super.menu(for: event)
    }
}

/// The rows of the table, and the delegate of its menu, writing down what they hear.
@MainActor final class RightClickSource: NSObject, NSTableViewDataSource, NSTableViewDelegate, NSMenuDelegate {
    var entries: [String] = []
    var timers: [Timer] = []
    weak var table: NSTableView?

    func numberOfRows(in tableView: NSTableView) -> Int { 3 }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cell = LoggingCellView(frame: NSRect(x: 0, y: 0, width: 200, height: 20))
        cell.log = self
        let text = NSTextField(labelWithString: "row \(row)")
        text.frame = NSRect(x: 0, y: 2, width: 200, height: 16)
        cell.addSubview(text)
        cell.textField = text
        return cell
    }

    func menuNeedsUpdate(_ menu: NSMenu) { entries.append("menuNeedsUpdate row \(table?.clickedRow ?? -9)") }

    func menuWillOpen(_ menu: NSMenu) {
        entries.append("menuWillOpen row \(table?.clickedRow ?? -9)")
        closeSoon(menu, source: self)
    }

    func menuDidClose(_ menu: NSMenu) {
        entries.append("menuDidClose row \(table?.clickedRow ?? -9)")
        stopClosing(self)
    }
}

@MainActor func contextMenu(_ source: RightClickSource) -> NSMenu {
    let menu = NSMenu(title: "")
    menu.addItem(NSMenuItem(title: "Rename", action: nil, keyEquivalent: ""))
    menu.delegate = source
    return menu
}

@MainActor
@Suite("NativeMacRightClick", .serialized)
struct NativeMacRightClickTests {
    @Test func aRightClickOnARowAsksTheTableAndKeepsTheClickedRow() {
        let source = RightClickSource()
        let table = rightClickTable(source)
        table.window!.sendEvent(mouseEvent(.rightMouseDown, table, row: 2))
        #expect(source.entries == ["rightMouseDown", "menu(for:) right row 2 column 0"])
        #expect(table.clickedRow == 2 && table.clickedColumn == 0)
        #expect(table.selectedRow == 0)
    }

    @Test func theMenuOfACellViewIsNotAsked() {
        let source = RightClickSource()
        let table = rightClickTable(source)
        let cell = table.view(atColumn: 0, row: 1, makeIfNecessary: false)
        cell?.menu = contextMenu(source)
        table.window!.sendEvent(mouseEvent(.rightMouseDown, table, row: 1))
        #expect(source.entries == ["rightMouseDown", "menu(for:) right row 1 column 0"])
    }

    @Test func theTableGivesItsMenuEvenBelowTheRows() {
        let source = RightClickSource()
        let table = rightClickTable(source)
        let menu = contextMenu(source)
        table.menu = menu
        #expect(table.menu(for: mouseEvent(.rightMouseDown, table, row: -1)) === menu)
        #expect(table.clickedRow == -1)
        #expect(table.menu(for: mouseEvent(.rightMouseDown, table, row: 1)) === menu)
        #expect(table.clickedRow == 1 && table.clickedColumn == 0)
    }

    // A click with Control is not checked here: the table's tracking loop after it waits for the mouse up and
    // blocks the other tests. Measured in a running application: the window asks the table for its menu with the
    // click itself (clicked row 1), and, with no menu, the table hears a mouse down, selects row 1, and its clicked
    // row goes back to -1. `RightClickAppKitAPITests.aClickWithControlAndNoMenuIsAClick` checks that on Windows.

    @Test func aRightClickOpensTheMenuInTheOrderOfAppKit() {
        let source = RightClickSource()
        let table = rightClickTable(source)
        table.menu = contextMenu(source)
        table.window!.sendEvent(mouseEvent(.rightMouseDown, table, row: 2))
        #expect(source.entries == [
            "rightMouseDown", "menu(for:) right row 2 column 0", "menuNeedsUpdate row 2", "menuWillOpen row 2",
            "willOpenMenu row 2", "menuDidClose row 2", "didCloseMenu row 2",
        ])
        #expect(table.clickedRow == 2)
        #expect(table.selectedRow == 0)
    }
}
#endif
