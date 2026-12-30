#if !canImport(AppKit)
import Foundation

/// The viewport that clips a scroll view document.
///
/// - Note: Pending in AtomicKit: Stores viewport and inset settings. Clipping and scrolling are pending.
open class NSClipView: NSView {
    private var pendingAutomaticallyAdjustsContentInsets: Bool = true

    /// Whether the viewport adjusts its insets automatically.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var automaticallyAdjustsContentInsets: Bool {
        get {
            AtomicKitPending.note("NSClipView.automaticallyAdjustsContentInsets")
            return pendingAutomaticallyAdjustsContentInsets
        }
        set {
            AtomicKitPending.note("NSClipView.automaticallyAdjustsContentInsets")
            pendingAutomaticallyAdjustsContentInsets = newValue
        }
    }

    private var pendingContentInsets: NSEdgeInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)

    /// The insets around the clipped document.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var contentInsets: NSEdgeInsets {
        get {
            AtomicKitPending.note("NSClipView.contentInsets")
            return pendingContentInsets
        }
        set {
            AtomicKitPending.note("NSClipView.contentInsets")
            pendingContentInsets = newValue
        }
    }

    /// Creates the control at the given frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes its configuration.
    public override init(frame frameRect: NSRect = .zero) {
        AtomicKitPending.note("NSClipView.init(frame:)")
        super.init(frame: frameRect)
    }
}
#endif
