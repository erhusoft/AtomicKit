#if !canImport(AppKit)
import Foundation
import AtomicGraphics

extension NSTableView {
    /// The arrow keys a table answers.
    enum ArrowKey {
        case up, down, left, right
    }

    /// The arrow of a key event, by the Mac key code or by the character AppKit gives it.
    static func arrowKey(of event: NSEvent) -> ArrowKey? {
        switch event.keyCode {
        case 126: return .up
        case 125: return .down
        case 123: return .left
        case 124: return .right
        default: break
        }
        switch event.charactersIgnoringModifiers?.unicodeScalars.first?.value {
        case 0xF700: return .up
        case 0xF701: return .down
        case 0xF702: return .left
        case 0xF703: return .right
        default: return nil
        }
    }
}

extension NSTableView {
    /// Where an event happened, in the table's coordinates. The window hands a click to the deepest view under it,
    /// in that view's coordinates, and it comes up the responder chain as it is: the point is taken from that view.
    func location(of event: NSEvent) -> NSPoint {
        if let window, let hit = window.mouseActionView, hit !== self, hit.isDescendant(of: self) {
            return convert(event.locationInWindow, from: hit)
        }
        return event.locationInWindow
    }
}

extension NSTableView {
    /// A click selects its row, as on the Mac: alone; with Command, added or taken away when several may be
    /// selected; with Shift, the rows from the anchor to it. A click below the rows selects none, when no selection
    /// is allowed. The selection tells while it changes and when it changed; the action goes on the mouse up.
    func handleMouseDown(_ event: NSEvent) {
        if window?.firstResponder !== self { window?.makeFirstResponder(self) }
        let point = location(of: event)
        pendingClick = nil
        clickedRow = -1
        clickedColumn = -1
        if clickedDisclosure(at: point, modifiers: event.modifierFlags) { return }
        let row = row(at: point)
        pendingClick = (row, column(at: point), event.clickCount)
        guard event.clickCount < 2 else { return }
        let modifiers = event.modifierFlags
        var new = selectedIndexes
        var last = lastSelectedRow
        if row < 0 {
            if allowsEmptySelection { new = [] }
        } else if modifiers.contains(.command), allowsMultipleSelection {
            if new.contains(row) {
                if new.count > 1 || allowsEmptySelection { new.remove(row) }
            } else {
                new.insert(row)
                last = row
                selectionAnchor = row
            }
        } else if modifiers.contains(.shift), allowsMultipleSelection, selectionAnchor >= 0 {
            new = IndexSet(integersIn: min(selectionAnchor, row)...max(selectionAnchor, row))
            last = row
        } else {
            new = IndexSet(integer: row)
            last = row
            selectionAnchor = row
        }
        lastSelectedRow = last
        setSelection(new, notifyingWhileChanging: true)
    }

    /// The mouse up ends the click: the clicked row and column are known, and the action goes to the target, or the
    /// double action on a double click (`AppKit.NSTableView.doubleAction`).
    /// Returns false when no click of the table is pending, so the event goes on up the chain.
    func handleMouseUp(_ event: NSEvent) -> Bool {
        guard let click = pendingClick else { return false }
        pendingClick = nil
        clickedRow = click.row
        clickedColumn = click.column
        if click.count >= 2, let doubleAction {
            sendAction(doubleAction, to: target)
        } else if click.count < 2 {
            if let onAction { onAction(self) } else { sendAction(action, to: target) }
        }
        // The clicked row holds while the action runs, as in AppKit.
        clickedRow = -1
        clickedColumn = -1
        return true
    }

    /// The arrows move the selection, as on the Mac: Down to the next row, Up to the one before; with none selected,
    /// Down goes to the first row and Up to the last. With Shift, when several may be selected, the rows from the
    /// anchor follow; when only one may, Shift changes nothing. The table tells while the selection changes, then
    /// that it changed. Other keys go up the responder chain.
    /// Returns false for the keys the table does not answer.
    func handleKeyDown(_ event: NSEvent) -> Bool {
        guard let key = NSTableView.arrowKey(of: event), key == .up || key == .down else { return false }
        let count = numberOfRows
        guard count > 0 else { return true }
        let step = key == .down ? 1 : -1
        if event.modifierFlags.contains(.shift), allowsMultipleSelection {
            guard selectedRow >= 0 else { return true }
            let anchor = selectionAnchor >= 0 ? selectionAnchor : selectedRow
            let target = selectedRow + step
            guard target >= 0, target < count else { return true }
            lastSelectedRow = target
            setSelection(IndexSet(integersIn: min(anchor, target)...max(anchor, target)), notifyingWhileChanging: true)
            selectionAnchor = anchor
            scrollRowToVisible(target)
            return true
        }
        let target = selectedRow < 0 ? (key == .down ? 0 : count - 1) : selectedRow + step
        guard target >= 0, target < count else { return true }
        lastSelectedRow = target
        selectionAnchor = target
        setSelection(IndexSet(integer: target), notifyingWhileChanging: true)
        scrollRowToVisible(target)
        return true
    }
}
#endif
