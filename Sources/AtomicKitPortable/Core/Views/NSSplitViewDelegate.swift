#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// Supplies constraints and resizing callbacks for a split view.
///
/// - Note: Pending in AtomicKit: Split view callbacks are declared but are not dispatched.
@MainActor
public protocol NSSplitViewDelegate: AnyObject {
    /// Asks the delegate to constrain a proposed divider position.
    ///
    /// - Note: Pending in AtomicKit: Split views do not invoke this callback yet.
    func splitView(_ splitView: NSSplitView, constrainSplitPosition proposedPosition: AtomicGraphics.CGFloat, ofSubviewAt dividerIndex: Int) -> AtomicGraphics.CGFloat

    /// Asks whether a divider should be hidden.
    ///
    /// - Note: Pending in AtomicKit: Split views do not invoke this callback yet.
    func splitView(_ splitView: NSSplitView, shouldHideDividerAt dividerIndex: Int) -> Bool

    /// Receives a notification after the split view resizes.
    ///
    /// - Note: Pending in AtomicKit: Split views do not invoke this callback yet.
    func splitViewDidResizeSubviews(_ notification: Notification)
}

extension NSSplitViewDelegate {
    /// Asks the delegate to constrain a proposed divider position.
    ///
    /// - Note: Pending in AtomicKit: Provides a default for the optional callback.
    public func splitView(_ splitView: NSSplitView, constrainSplitPosition proposedPosition: AtomicGraphics.CGFloat, ofSubviewAt dividerIndex: Int) -> AtomicGraphics.CGFloat {
        AtomicKitPending.note("NSSplitViewDelegate.splitView(_:constrainSplitPosition:ofSubviewAt:)")
        return proposedPosition
    }

    /// Asks whether a divider should be hidden.
    ///
    /// - Note: Pending in AtomicKit: Provides a default for the optional callback.
    public func splitView(_ splitView: NSSplitView, shouldHideDividerAt dividerIndex: Int) -> Bool {
        AtomicKitPending.note("NSSplitViewDelegate.splitView(_:shouldHideDividerAt:)")
        return false
    }

    /// Receives a notification after the split view resizes.
    ///
    /// - Note: Pending in AtomicKit: Provides a default for the optional callback.
    public func splitViewDidResizeSubviews(_ notification: Notification) {
        AtomicKitPending.note("NSSplitViewDelegate.splitViewDidResizeSubviews(_:)")
    }
}
#endif
