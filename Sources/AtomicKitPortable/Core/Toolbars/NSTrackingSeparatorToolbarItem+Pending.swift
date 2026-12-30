#if !canImport(AppKit)
import Foundation

extension NSTrackingSeparatorToolbarItem {
    /// Creates a toolbar separator associated with a split divider.
    public convenience init(identifier: NSToolbarItem.Identifier, splitView: NSSplitView, dividerIndex: Int) {
        self.init(identifier: identifier, splitView: splitView as AnyObject, dividerIndex: dividerIndex)
    }
}
#endif
