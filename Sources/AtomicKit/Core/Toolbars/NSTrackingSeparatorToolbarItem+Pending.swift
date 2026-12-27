#if !canImport(AppKit)
import Foundation

extension NSTrackingSeparatorToolbarItem {
    /// Creates a toolbar separator associated with a split divider.
    ///
    /// - Note: Pending in AtomicKit: Stores the divider reference and index. Tracking its position requires split layout.
    public convenience init(identifier: NSToolbarItem.Identifier, splitView: NSSplitView, dividerIndex: Int) {
        AtomicKitPending.note("NSTrackingSeparatorToolbarItem.init(identifier:splitView:dividerIndex:)")
        self.init(identifier: identifier, splitView: splitView as AnyObject, dividerIndex: dividerIndex)
    }
}
#endif
