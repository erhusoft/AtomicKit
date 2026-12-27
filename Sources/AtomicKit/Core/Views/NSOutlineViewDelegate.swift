#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// Supplies outline presentation and selection callbacks.
///
/// - Note: Pending in AtomicKit: Defines the callbacks in Swift. The corresponding control does not dispatch them yet.
@MainActor
public protocol NSOutlineViewDelegate: AnyObject {
    /// Asks whether clipped cell contents can be expanded.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, shouldShowCellExpansionFor tableColumn: NSTableColumn?, item: Any) -> Bool

    /// Asks whether to display the disclosure control.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, shouldShowOutlineCellForItem item: Any) -> Bool

    /// Asks for the cell view displaying an item.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView?

    /// Asks for the row height of an item.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, heightOfRowByItem item: Any) -> AtomicGraphics.CGFloat

    /// Receives a notification when outline selection changes.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineViewSelectionDidChange(_ notification: Notification)

    /// Receives a notification when an item expands.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineViewItemDidExpand(_ notification: Notification)

    /// Receives a notification when an item collapses.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineViewItemDidCollapse(_ notification: Notification)

    /// Asks for the tooltip of an item at the pointer location.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, toolTipFor cell: NSCell, rect: NSRectPointer, tableColumn: NSTableColumn?, item: Any, mouseLocation: NSPoint) -> String
}

extension NSOutlineViewDelegate {
    /// Asks whether clipped cell contents can be expanded.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, shouldShowCellExpansionFor tableColumn: NSTableColumn?, item: Any) -> Bool {
        AtomicKitPending.note("NSOutlineViewDelegate.outlineView(_:shouldShowCellExpansionFor:item:)")
        return false
    }

    /// Asks whether to display the disclosure control.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, shouldShowOutlineCellForItem item: Any) -> Bool {
        AtomicKitPending.note("NSOutlineViewDelegate.outlineView(_:shouldShowOutlineCellForItem:)")
        return false
    }

    /// Asks for the cell view displaying an item.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
        AtomicKitPending.note("NSOutlineViewDelegate.outlineView(_:viewFor:item:)")
        return nil
    }

    /// Asks for the row height of an item.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, heightOfRowByItem item: Any) -> AtomicGraphics.CGFloat {
        AtomicKitPending.note("NSOutlineViewDelegate.outlineView(_:heightOfRowByItem:)")
        return 0
    }

    /// Receives a notification when outline selection changes.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineViewSelectionDidChange(_ notification: Notification) {
        AtomicKitPending.note("NSOutlineViewDelegate.outlineViewSelectionDidChange(_:)")
    }

    /// Receives a notification when an item expands.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineViewItemDidExpand(_ notification: Notification) {
        AtomicKitPending.note("NSOutlineViewDelegate.outlineViewItemDidExpand(_:)")
    }

    /// Receives a notification when an item collapses.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineViewItemDidCollapse(_ notification: Notification) {
        AtomicKitPending.note("NSOutlineViewDelegate.outlineViewItemDidCollapse(_:)")
    }

    /// Asks for the tooltip of an item at the pointer location.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, toolTipFor cell: NSCell, rect: NSRectPointer, tableColumn: NSTableColumn?, item: Any, mouseLocation: NSPoint) -> String {
        AtomicKitPending.note("NSOutlineViewDelegate.outlineView(_:toolTipFor:rect:tableColumn:item:mouseLocation:)")
        return ""
    }
}
#endif
