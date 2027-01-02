#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// Supplies outline presentation and selection callbacks (`AppKit.NSOutlineViewDelegate`).
///
/// Every callback is optional, as in AppKit: the defaults answer what a delegate that does not implement it means.
/// The notifications carry the outline as their object, and the item under the key `"NSObject"`.
@MainActor
public protocol NSOutlineViewDelegate: AnyObject {
    /// Asks whether clipped cell contents can be expanded.
    func outlineView(_ outlineView: NSOutlineView, shouldShowCellExpansionFor tableColumn: NSTableColumn?, item: Any) -> Bool

    /// Asks whether to display the disclosure control of an expandable item.
    func outlineView(_ outlineView: NSOutlineView, shouldShowOutlineCellForItem item: Any) -> Bool

    /// Asks for the cell view displaying an item.
    func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView?

    /// Asks for the row view of an item; nil takes the outline's own.
    func outlineView(_ outlineView: NSOutlineView, rowViewForItem item: Any) -> NSTableRowView?

    /// Asks for the row height of an item. A delegate that does not implement it leaves every row at `rowHeight`.
    func outlineView(_ outlineView: NSOutlineView, heightOfRowByItem item: Any) -> AtomicGraphics.CGFloat

    /// Asks whether an item may expand.
    func outlineView(_ outlineView: NSOutlineView, shouldExpandItem item: Any) -> Bool

    /// Asks whether an item may collapse.
    func outlineView(_ outlineView: NSOutlineView, shouldCollapseItem item: Any) -> Bool

    /// Receives a notification when outline selection changed.
    func outlineViewSelectionDidChange(_ notification: Notification)

    /// Receives a notification while a click changes the selection.
    func outlineViewSelectionIsChanging(_ notification: Notification)

    /// Receives a notification before an item expands.
    func outlineViewItemWillExpand(_ notification: Notification)

    /// Receives a notification when an item expanded.
    func outlineViewItemDidExpand(_ notification: Notification)

    /// Receives a notification before an item collapses.
    func outlineViewItemWillCollapse(_ notification: Notification)

    /// Receives a notification when an item collapsed.
    func outlineViewItemDidCollapse(_ notification: Notification)

    /// Receives a notification when a column changed width.
    func outlineViewColumnDidResize(_ notification: Notification)

    /// A row view came into the outline.
    func outlineView(_ outlineView: NSOutlineView, didAdd rowView: NSTableRowView, forRow row: Int)

    /// A row view left the outline.
    func outlineView(_ outlineView: NSOutlineView, didRemove rowView: NSTableRowView, forRow row: Int)

    /// Asks for the tooltip of an item at the pointer location.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, toolTipFor cell: NSCell, rect: NSRectPointer, tableColumn: NSTableColumn?, item: Any, mouseLocation: NSPoint) -> String
}

extension NSOutlineViewDelegate {
    public func outlineView(_ outlineView: NSOutlineView, shouldShowCellExpansionFor tableColumn: NSTableColumn?, item: Any) -> Bool { true }

    /// A delegate that does not say shows the disclosure control, as AppKit does.
    public func outlineView(_ outlineView: NSOutlineView, shouldShowOutlineCellForItem item: Any) -> Bool { true }

    public func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? { nil }

    public func outlineView(_ outlineView: NSOutlineView, rowViewForItem item: Any) -> NSTableRowView? { nil }

    /// Answers for a delegate that gives no heights: the row takes the outline's `rowHeight`.
    public func outlineView(_ outlineView: NSOutlineView, heightOfRowByItem item: Any) -> AtomicGraphics.CGFloat {
        outlineView.answeredWithDefaultHeight = true
        return outlineView.rowHeight
    }

    public func outlineView(_ outlineView: NSOutlineView, shouldExpandItem item: Any) -> Bool { true }

    public func outlineView(_ outlineView: NSOutlineView, shouldCollapseItem item: Any) -> Bool { true }

    public func outlineViewSelectionDidChange(_ notification: Notification) {}

    public func outlineViewSelectionIsChanging(_ notification: Notification) {}

    public func outlineViewItemWillExpand(_ notification: Notification) {}

    public func outlineViewItemDidExpand(_ notification: Notification) {}

    public func outlineViewItemWillCollapse(_ notification: Notification) {}

    public func outlineViewItemDidCollapse(_ notification: Notification) {}

    public func outlineViewColumnDidResize(_ notification: Notification) {}

    public func outlineView(_ outlineView: NSOutlineView, didAdd rowView: NSTableRowView, forRow row: Int) {}

    public func outlineView(_ outlineView: NSOutlineView, didRemove rowView: NSTableRowView, forRow row: Int) {}

    public func outlineView(_ outlineView: NSOutlineView, toolTipFor cell: NSCell, rect: NSRectPointer, tableColumn: NSTableColumn?, item: Any, mouseLocation: NSPoint) -> String {
        AtomicKitPending.note("NSOutlineViewDelegate.outlineView(_:toolTipFor:rect:tableColumn:item:mouseLocation:)")
        return ""
    }
}
#endif
