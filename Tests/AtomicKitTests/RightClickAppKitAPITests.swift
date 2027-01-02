#if !canImport(AppKit)
import Foundation
import Testing
import AtomicGraphics
@testable import AtomicKitPortable
import AtomicKit

// Clicks of the right button, or with Control, over a table on Windows. Each test that mirrors one in
// `Tests/AtomicKitNativeMacTests/NativeMacRightClickTests.swift`, measured with AppKit on macOS 15, runs the same code
// and expects the same; only the helpers at the top differ. Here a menu that opens goes to a platform that writes it
// down and closes it at once.

// MARK: Helpers of Windows

/// A platform of the application that shows no menu, and writes down the ones it is asked to show; the rest it
/// leaves to the platform that was there, so that the other tests see no difference.
@MainActor final class RecordingPlatform: NSApplicationPlatform {
    static let current = RecordingPlatform()
    var shown: [(menu: NSMenu, location: AtomicKitPortable.NSPoint, view: NSView?)] = []
    var original: (any NSApplicationPlatform)?

    /// Puts itself in place of the platform, once.
    func install() {
        if NSApplication.platform !== self {
            original = NSApplication.platform
            NSApplication.platform = self
        }
        shown = []
    }

    func runEventLoop(while isRunning: @escaping () -> Bool) { original?.runEventLoop(while: isRunning) }
    func stopEventLoop() { original?.stopEventLoop() }
    var systemIsDark: Bool { original?.systemIsDark ?? false }
    func show(_ cursor: NSCursor) { original?.show(cursor) }
    func popUp(_ menu: NSMenu, positioning item: NSMenuItem?, at location: AtomicKitPortable.NSPoint,
               in view: NSView?) -> Bool {
        shown.append((menu, location, view))
        return false
    }
    func animate(duration: TimeInterval, step: @escaping (Double) -> Void, done: @escaping () -> Void) {
        if let original { original.animate(duration: duration, step: step, done: done) } else { done() }
    }
    func nextEvent(matching mask: NSEventEventTypeMask, dequeue: Bool) -> NSEvent? {
        original?.nextEvent(matching: mask, dequeue: dequeue)
    }
}

/// A window without a screen holding a table of three rows in a scroll view, the first row selected. Menus go to the
/// recording platform from here on.
@MainActor func rightClickTable(_ source: RightClickSource) -> LoggingTable {
    RecordingPlatform.current.install()
    let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 300, height: 200), styleMask: [.titled])
    window.backend = HeadlessWindowBackend()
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
    table.reloadData()
    scrollView.layoutSubtreeIfNeeded()
    table.layoutSubtreeIfNeeded()
    table.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
    source.entries = []
    return table
}

/// A point in the table's coordinates, as its window gets it.
@MainActor func windowPoint(_ table: NSTableView, _ point: AtomicKitPortable.NSPoint) -> AtomicKitPortable.NSPoint {
    table.convert(point, to: nil)
}

/// The middle of a row, or a point below the rows for -1.
@MainActor func pointOfRow(_ table: NSTableView, _ row: Int) -> AtomicKitPortable.NSPoint {
    guard row >= 0 else { return NSPoint(x: 50, y: table.rect(ofRow: table.numberOfRows - 1).maxY + 30) }
    let rect = table.rect(ofRow: row)
    return NSPoint(x: 50, y: rect.midY)
}

/// A mouse event at a point of the table. The table fills its window from the top left, so the point is the same
/// in the window and in the table, as a view is handed it on Windows.
@MainActor func mouseEvent(_ type: NSEventType, _ table: NSTableView, row: Int,
                           flags: NSEvent.ModifierFlags = []) -> NSEvent {
    NSEvent(type: type, location: windowPoint(table, pointOfRow(table, row)), modifierFlags: flags)
}

/// No menu stays open here: the recording platform closes it at once.
@MainActor func closeSoon(_ menu: NSMenu, source: RightClickSource) {}

@MainActor func stopClosing(_ source: RightClickSource) {}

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
@Suite("RightClickAppKitAPI", .serialized)
struct RightClickAppKitAPITests {
    // Mirrors NativeMacRightClickTests.aRightClickOnARowAsksTheTableAndKeepsTheClickedRow.
    @Test func aRightClickOnARowAsksTheTableAndKeepsTheClickedRow() {
        let source = RightClickSource()
        let table = rightClickTable(source)
        table.window!.sendEvent(mouseEvent(.rightMouseDown, table, row: 2))
        #expect(source.entries == ["rightMouseDown", "menu(for:) right row 2 column 0"])
        #expect(table.clickedRow == 2 && table.clickedColumn == 0)
        #expect(table.selectedRow == 0)
    }

    // Mirrors NativeMacRightClickTests.theMenuOfACellViewIsNotAsked.
    @Test func theMenuOfACellViewIsNotAsked() {
        let source = RightClickSource()
        let table = rightClickTable(source)
        let cell = table.view(atColumn: 0, row: 1, makeIfNecessary: false)
        cell?.menu = contextMenu(source)
        table.window!.sendEvent(mouseEvent(.rightMouseDown, table, row: 1))
        #expect(source.entries == ["rightMouseDown", "menu(for:) right row 1 column 0"])
    }

    // Mirrors NativeMacRightClickTests.theTableGivesItsMenuEvenBelowTheRows.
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

    // Not in NativeMacRightClickTests, where the table's tracking loop blocks a test: what a running application
    // showed on macOS 15. The window asks the table for its menu with the click itself; with none, the table hears
    // a mouse down, selects the row, and its clicked row goes back to -1 after the click.
    @Test func aClickWithControlAndNoMenuIsAClick() {
        let source = RightClickSource()
        let table = rightClickTable(source)
        let point = windowPoint(table, pointOfRow(table, 1))
        table.window!.sendEvent(NSEvent(type: .leftMouseDown, location: point, modifierFlags: .control))
        table.window!.sendEvent(NSEvent(type: .leftMouseUp, location: point, modifierFlags: .control))
        #expect(source.entries == ["menu(for:) left row 1 column 0", "mouseDown"])
        #expect(table.selectedRow == 1)
        #expect(table.clickedRow == -1)
    }

    // Not in NativeMacRightClickTests: a click with Control over a table with a menu opens it as a right click does.
    @Test func aClickWithControlOpensTheMenu() {
        let source = RightClickSource()
        let table = rightClickTable(source)
        table.menu = contextMenu(source)
        let point = windowPoint(table, pointOfRow(table, 1))
        table.window!.sendEvent(NSEvent(type: .leftMouseDown, location: point, modifierFlags: .control))
        #expect(source.entries == [
            "menu(for:) left row 1 column 0", "menuNeedsUpdate row 1", "menuWillOpen row 1", "willOpenMenu row 1",
            "menuDidClose row 1", "didCloseMenu row 1",
        ])
        #expect(table.selectedRow == 0)
        #expect(RecordingPlatform.current.shown.count == 1)
    }

    // Not in NativeMacRightClickTests: the menu is shown where the click was, in the table's coordinates.
    @Test func theMenuShowsWhereTheClickWas() {
        let source = RightClickSource()
        let table = rightClickTable(source)
        let menu = contextMenu(source)
        table.menu = menu
        table.window!.sendEvent(mouseEvent(.rightMouseDown, table, row: 2))
        let shown = RecordingPlatform.current.shown
        #expect(shown.count == 1)
        #expect(shown.first?.menu === menu && shown.first?.view === table)
        #expect(shown.first?.location == pointOfRow(table, 2))
    }

    // Mirrors NativeMacRightClickTests.aRightClickOpensTheMenuInTheOrderOfAppKit.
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
