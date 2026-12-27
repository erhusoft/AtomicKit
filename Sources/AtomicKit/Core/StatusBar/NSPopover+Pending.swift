#if !canImport(AppKit)
import Foundation

/// The edge of a rectangle to which a popover attaches.
public typealias NSRectEdge = NSPopover.Edge

extension NSPopover {
    /// Whether the popover uses a transition when showing or hiding.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    public var animates: Bool {
        get {
            AtomicKitPending.note("NSPopover.animates")
            return pendingAnimates
        }
        set {
            AtomicKitPending.note("NSPopover.animates")
            pendingAnimates = newValue
        }
    }

    /// Shows the popover next to the given region of a view.
    public func show(relativeTo positioningRect: NSRect, of positioningView: NSView, preferredEdge: NSRectEdge) {
        show(relativeTo: positioningRect, of: positioningView as AnyObject, preferredEdge: preferredEdge)
    }
}
#endif
