#if !canImport(AppKit)
import Foundation

/// A control for navigating the visible portion of content.
///
/// - Note: Pending in AtomicKit: Stores its size category through NSControl. Scrolling is pending.
open class NSScroller: NSControl {
    /// Creates the control at the given frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes its configuration.
    public override init(frame frameRect: NSRect = .zero) {
        AtomicKitPending.note("NSScroller.init(frame:)")
        super.init(frame: frameRect)
    }
}
#endif
