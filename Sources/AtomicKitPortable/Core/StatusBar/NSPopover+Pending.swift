#if !canImport(AppKit)
import Foundation

/// The edge of a rectangle to which a popover attaches.
public typealias NSRectEdge = NSPopover.Edge

extension NSPopover {
    /// Shows the popover next to the given region of a view.
    public func show(relativeTo positioningRect: NSRect, of positioningView: NSView, preferredEdge: NSRectEdge) {
        show(relativeTo: positioningRect, of: positioningView as AnyObject, preferredEdge: preferredEdge)
    }
}
#endif
