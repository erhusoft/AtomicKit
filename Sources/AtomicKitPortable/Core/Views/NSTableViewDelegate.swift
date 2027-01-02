#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// Supplies row presentation and selection callbacks (`AppKit.NSTableViewDelegate`).
///
/// Every callback is optional, as in AppKit: the defaults answer what a delegate that does not implement it means.
@MainActor
public protocol NSTableViewDelegate: AnyObject {
    /// Asks for the view hosting a row; nil takes the table's own.
    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView?

    /// Asks for the height of a row. A delegate that does not implement it leaves every row at `rowHeight`.
    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> AtomicGraphics.CGFloat

    /// Asks for the view at a row and column.
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView?

    /// Receives a notification when the selection changed.
    func tableViewSelectionDidChange(_ notification: Notification)

    /// Receives a notification while a click changes the selection.
    func tableViewSelectionIsChanging(_ notification: Notification)

    /// Receives a notification when a column changed width.
    func tableViewColumnDidResize(_ notification: Notification)

    /// A row view came into the table.
    func tableView(_ tableView: NSTableView, didAdd rowView: NSTableRowView, forRow row: Int)

    /// A row view left the table.
    func tableView(_ tableView: NSTableView, didRemove rowView: NSTableRowView, forRow row: Int)
}

extension NSTableViewDelegate {
    public func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? { nil }

    /// Answers for a delegate that gives no heights: the row takes the table's `rowHeight`.
    public func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> AtomicGraphics.CGFloat {
        tableView.answeredWithDefaultHeight = true
        return tableView.rowHeight
    }

    public func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? { nil }

    public func tableViewSelectionDidChange(_ notification: Notification) {}

    public func tableViewSelectionIsChanging(_ notification: Notification) {}

    public func tableViewColumnDidResize(_ notification: Notification) {}

    public func tableView(_ tableView: NSTableView, didAdd rowView: NSTableRowView, forRow row: Int) {}

    public func tableView(_ tableView: NSTableView, didRemove rowView: NSTableRowView, forRow row: Int) {}
}
#endif
