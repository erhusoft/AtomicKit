#if !canImport(AppKit)
import Foundation

/// Supplies the hierarchical data and drop callbacks for an outline.
///
/// - Note: Pending in AtomicKit: Defines the callbacks in Swift. The corresponding control does not dispatch them yet.
@MainActor
public protocol NSOutlineViewDataSource: AnyObject {
    /// Asks how many children are under an item.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int

    /// Asks for a child at the given index.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any

    /// Asks whether an item can show children.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool

    /// Resolves a stored value to an item.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func outlineView(_ outlineView: NSOutlineView, itemForPersistentObject object: Any) -> Any?

    /// Asks for a storable value that identifies an item.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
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
    /// Asks how many children are under an item.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
        AtomicKitPending.note("NSOutlineViewDataSource.outlineView(_:numberOfChildrenOfItem:)")
        return 0
    }

    /// Asks for a child at the given index.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
        AtomicKitPending.note("NSOutlineViewDataSource.outlineView(_:child:ofItem:)")
        return NSNull()
    }

    /// Asks whether an item can show children.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool {
        AtomicKitPending.note("NSOutlineViewDataSource.outlineView(_:isItemExpandable:)")
        return false
    }

    /// Resolves a stored value to an item.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, itemForPersistentObject object: Any) -> Any? {
        AtomicKitPending.note("NSOutlineViewDataSource.outlineView(_:itemForPersistentObject:)")
        return nil
    }

    /// Asks for a storable value that identifies an item.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, persistentObjectForItem item: Any?) -> Any? {
        AtomicKitPending.note("NSOutlineViewDataSource.outlineView(_:persistentObjectForItem:)")
        return nil
    }

    /// Asks for a representation that can be placed on a drag pasteboard.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, pasteboardWriterForItem item: Any) -> (any NSPasteboardWriting)? {
        AtomicKitPending.note("NSOutlineViewDataSource.outlineView(_:pasteboardWriterForItem:)")
        return nil
    }

    /// Asks which operation is allowed at a proposed drop destination.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, validateDrop info: any NSDraggingInfo, proposedItem item: Any?, proposedChildIndex index: Int) -> NSDragOperation {
        AtomicKitPending.note("NSOutlineViewDataSource.outlineView(_:validateDrop:proposedItem:proposedChildIndex:)")
        return []
    }

    /// Asks the data source to process a drop.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func outlineView(_ outlineView: NSOutlineView, acceptDrop info: any NSDraggingInfo, item: Any?, childIndex index: Int) -> Bool {
        AtomicKitPending.note("NSOutlineViewDataSource.outlineView(_:acceptDrop:item:childIndex:)")
        return false
    }
}
#endif
