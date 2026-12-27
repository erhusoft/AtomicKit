#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// A controller for the sections of a split view.
///
/// - Note: Pending in AtomicKit: Stores the split view and its items. Pane layout is pending.
open class NSSplitViewController: NSViewController, NSSplitViewDelegate {
    private var pendingSplitView: NSSplitView = NSSplitView(frame: .zero)

    /// The split view managed by the controller.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var splitView: NSSplitView {
        get {
            AtomicKitPending.note("NSSplitViewController.splitView")
            return pendingSplitView
        }
        set {
            AtomicKitPending.note("NSSplitViewController.splitView")
            pendingSplitView = newValue
        }
    }

    private var pendingSplitViewItems: [NSSplitViewItem] = []

    /// The items managed by the controller.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var splitViewItems: [NSSplitViewItem] {
        get {
            AtomicKitPending.note("NSSplitViewController.splitViewItems")
            return pendingSplitViewItems
        }
        set {
            AtomicKitPending.note("NSSplitViewController.splitViewItems")
            pendingSplitViewItems = newValue
        }
    }

    /// Appends a pane to the controller.
    ///
    /// - Note: Pending in AtomicKit: Appends the item to the stored list.
    open func addSplitViewItem(_ splitViewItem: NSSplitViewItem) {
        AtomicKitPending.note("NSSplitViewController.addSplitViewItem(_:)")
        pendingSplitViewItems.append(splitViewItem)
    }

    /// Loads the split view as the controller view.
    ///
    /// - Note: Pending in AtomicKit: Assigns the configured split view.
    open override func loadView() {
        AtomicKitPending.note("NSSplitViewController.loadView()")
        view = pendingSplitView
    }

    /// Asks the delegate to constrain a proposed divider position.
    ///
    /// - Note: Pending in AtomicKit: Provides a neutral result for the delegate callback.
    open func splitView(_ splitView: NSSplitView, constrainSplitPosition proposedPosition: AtomicGraphics.CGFloat, ofSubviewAt dividerIndex: Int) -> AtomicGraphics.CGFloat {
        AtomicKitPending.note("NSSplitViewController.splitView(_:constrainSplitPosition:ofSubviewAt:)")
        return proposedPosition
    }

    /// Asks whether a divider should be hidden.
    ///
    /// - Note: Pending in AtomicKit: Provides a neutral result for the delegate callback.
    open func splitView(_ splitView: NSSplitView, shouldHideDividerAt dividerIndex: Int) -> Bool {
        AtomicKitPending.note("NSSplitViewController.splitView(_:shouldHideDividerAt:)")
        return false
    }

    /// Receives a notification after the split view resizes.
    ///
    /// - Note: Pending in AtomicKit: Provides a neutral result for the delegate callback.
    open func splitViewDidResizeSubviews(_ notification: Notification) {
        AtomicKitPending.note("NSSplitViewController.splitViewDidResizeSubviews(_:)")
    }
}
#endif
