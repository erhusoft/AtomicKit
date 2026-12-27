#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// Supplies row presentation and selection callbacks.
///
/// - Note: Pending in AtomicKit: Defines the callbacks in Swift. The corresponding control does not dispatch them yet.
@MainActor
public protocol NSTableViewDelegate: AnyObject {
    /// Asks for the view hosting a row.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView?

    /// Asks for the height of a row.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> AtomicGraphics.CGFloat

    /// Asks for the view at a row and column.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView?

    /// Receives a notification when the selection changes.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func tableViewSelectionDidChange(_ notification: Notification)
}

extension NSTableViewDelegate {
    /// Asks for the view hosting a row.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        AtomicKitPending.note("NSTableViewDelegate.tableView(_:rowViewForRow:)")
        return nil
    }

    /// Asks for the height of a row.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> AtomicGraphics.CGFloat {
        AtomicKitPending.note("NSTableViewDelegate.tableView(_:heightOfRow:)")
        return 0
    }

    /// Asks for the view at a row and column.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        AtomicKitPending.note("NSTableViewDelegate.tableView(_:viewFor:row:)")
        return nil
    }

    /// Receives a notification when the selection changes.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func tableViewSelectionDidChange(_ notification: Notification) {
        AtomicKitPending.note("NSTableViewDelegate.tableViewSelectionDidChange(_:)")
    }
}
#endif
