#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// A table that groups rows into expandable branches.
///
/// - Note: Pending in AtomicKit: Stores outline settings. Tree layout and interaction are pending.
open class NSOutlineView: NSTableView {
    /// The delegate supplying outline presentation and selection callbacks.
    ///
    /// - Note: Pending in AtomicKit: Stores the delegate reference in the table.
    @_nonoverride
    open var delegate: (any NSOutlineViewDelegate)? {
        get {
            AtomicKitPending.note("NSOutlineView.delegate")
            return pendingDelegate as? any NSOutlineViewDelegate
        }
        set {
            AtomicKitPending.note("NSOutlineView.delegate")
            pendingDelegate = newValue
        }
    }

    /// The source of the hierarchical rows.
    ///
    /// - Note: Pending in AtomicKit: Stores the delegate reference in the table.
    @_nonoverride
    open var dataSource: (any NSOutlineViewDataSource)? {
        get {
            AtomicKitPending.note("NSOutlineView.dataSource")
            return pendingDataSource as? any NSOutlineViewDataSource
        }
        set {
            AtomicKitPending.note("NSOutlineView.dataSource")
            pendingDataSource = newValue
        }
    }

    private var pendingAutosaveExpandedItems: Bool = false

    /// Whether expanded rows are saved between runs.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var autosaveExpandedItems: Bool {
        get {
            AtomicKitPending.note("NSOutlineView.autosaveExpandedItems")
            return pendingAutosaveExpandedItems
        }
        set {
            AtomicKitPending.note("NSOutlineView.autosaveExpandedItems")
            pendingAutosaveExpandedItems = newValue
        }
    }

    private var pendingIndentationPerLevel: AtomicGraphics.CGFloat = 0

    /// The horizontal indent added for each level.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var indentationPerLevel: AtomicGraphics.CGFloat {
        get {
            AtomicKitPending.note("NSOutlineView.indentationPerLevel")
            return pendingIndentationPerLevel
        }
        set {
            AtomicKitPending.note("NSOutlineView.indentationPerLevel")
            pendingIndentationPerLevel = newValue
        }
    }

    /// Finds the index of an item among its siblings.
    ///
    /// - Note: Pending in AtomicKit: Returns -1.
    open func childIndex(forItem item: Any) -> Int {
        AtomicKitPending.note("NSOutlineView.childIndex(forItem:)")
        return -1
    }

    /// Collapses an item.
    ///
    /// - Note: Pending in AtomicKit: Requires outline row layout.
    open func collapseItem(_ item: Any?) {
        AtomicKitPending.note("NSOutlineView.collapseItem(_:)")
    }

    /// Reveals the children of an item.
    ///
    /// - Note: Pending in AtomicKit: Requires outline row layout.
    open func expandItem(_ item: Any?) {
        AtomicKitPending.note("NSOutlineView.expandItem(_:)")
    }

    /// Expands an item and optionally its descendants.
    ///
    /// - Note: Pending in AtomicKit: Requires outline row layout.
    open func expandItem(_ item: Any?, expandChildren: Bool) {
        AtomicKitPending.note("NSOutlineView.expandItem(_:expandChildren:)")
    }

    /// Checks whether the children of an item are visible.
    ///
    /// - Note: Pending in AtomicKit: Returns false.
    open func isItemExpanded(_ item: Any?) -> Bool {
        AtomicKitPending.note("NSOutlineView.isItemExpanded(_:)")
        return false
    }

    /// Finds the item at a visible row index.
    ///
    /// - Note: Pending in AtomicKit: Returns nil.
    open func item(atRow row: Int) -> Any? {
        AtomicKitPending.note("NSOutlineView.item(atRow:)")
        return nil
    }

    /// Finds the depth of an item in the hierarchy.
    ///
    /// - Note: Pending in AtomicKit: Returns -1.
    open func level(forItem item: Any?) -> Int {
        AtomicKitPending.note("NSOutlineView.level(forItem:)")
        return -1
    }

    /// Finds the parent of an item.
    ///
    /// - Note: Pending in AtomicKit: Returns nil.
    open func parent(forItem item: Any?) -> Any? {
        AtomicKitPending.note("NSOutlineView.parent(forItem:)")
        return nil
    }

    /// Reloads an item and optionally its children.
    ///
    /// - Note: Pending in AtomicKit: Requires outline row layout.
    open func reloadItem(_ item: Any?, reloadChildren: Bool) {
        AtomicKitPending.note("NSOutlineView.reloadItem(_:reloadChildren:)")
    }

    /// Removes child rows from a branch.
    ///
    /// - Note: Pending in AtomicKit: Requires outline row layout.
    open func removeItems(at indexes: IndexSet, inParent parent: Any?, withAnimation animationOptions: NSTableView.AnimationOptions = []) {
        AtomicKitPending.note("NSOutlineView.removeItems(at:inParent:withAnimation:)")
    }

    /// Finds the visible row index for an item.
    ///
    /// - Note: Pending in AtomicKit: Returns -1.
    open func row(forItem item: Any?) -> Int {
        AtomicKitPending.note("NSOutlineView.row(forItem:)")
        return -1
    }

    /// Sets the branch and child position used for a drop.
    ///
    /// - Note: Pending in AtomicKit: Requires outline drag behavior.
    open func setDropItem(_ item: Any?, dropChildIndex index: Int) {
        AtomicKitPending.note("NSOutlineView.setDropItem(_:dropChildIndex:)")
    }
}
#endif
