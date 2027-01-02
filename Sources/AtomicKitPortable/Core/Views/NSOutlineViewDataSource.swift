#if !canImport(AppKit)
import Foundation

/// Supplies the hierarchical data and drop callbacks for an outline (`AppKit.NSOutlineViewDataSource`).
///
/// Every callback is optional, as in AppKit. The item `nil` stands for the root, whose children are the top rows.
@MainActor
public protocol NSOutlineViewDataSource: AnyObject {
    /// Asks how many children are under an item.
    func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int

    /// Asks for a child at the given index.
    func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any

    /// Asks whether an item can show children.
    func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool

    /// Resolves a stored value to an item, to expand again what was saved with `autosaveExpandedItems`.
    func outlineView(_ outlineView: NSOutlineView, itemForPersistentObject object: Any) -> Any?

    /// Asks for a storable value that identifies an item, to save it with `autosaveExpandedItems`.
    func outlineView(_ outlineView: NSOutlineView, persistentObjectForItem item: Any?) -> Any?

    /// Asks for a representation that can be placed on a drag pasteboard.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, pasteboardWriterForItem item: Any) -> (any NSPasteboardWriting)?

    /// Asks which operation is allowed at a proposed drop destination.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, validateDrop info: any NSDraggingInfo, proposedItem item: Any?, proposedChildIndex index: Int) -> NSDragOperation

    /// Asks the data source to process a drop.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, acceptDrop info: any NSDraggingInfo, item: Any?, childIndex index: Int) -> Bool
}

extension NSOutlineViewDataSource {
    public func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int { 0 }

    public func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any { NSNull() }

    public func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool { false }

    public func outlineView(_ outlineView: NSOutlineView, itemForPersistentObject object: Any) -> Any? { nil }

    public func outlineView(_ outlineView: NSOutlineView, persistentObjectForItem item: Any?) -> Any? { nil }

    public func outlineView(_ outlineView: NSOutlineView, pasteboardWriterForItem item: Any) -> (any NSPasteboardWriting)? {
        AtomicKitPending.note("NSOutlineViewDataSource.outlineView(_:pasteboardWriterForItem:)")
        return nil
    }

    public func outlineView(_ outlineView: NSOutlineView, validateDrop info: any NSDraggingInfo, proposedItem item: Any?, proposedChildIndex index: Int) -> NSDragOperation {
        AtomicKitPending.note("NSOutlineViewDataSource.outlineView(_:validateDrop:proposedItem:proposedChildIndex:)")
        return []
    }

    public func outlineView(_ outlineView: NSOutlineView, acceptDrop info: any NSDraggingInfo, item: Any?, childIndex index: Int) -> Bool {
        AtomicKitPending.note("NSOutlineViewDataSource.outlineView(_:acceptDrop:item:childIndex:)")
        return false
    }
}
#endif
