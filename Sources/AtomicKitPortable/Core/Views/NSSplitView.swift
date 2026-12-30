#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// A view that divides its content into panes.
///
/// - Note: Pending in AtomicKit: Stores split view settings. Dividers and resizing are pending.
open class NSSplitView: NSView {
    /// The visual treatment used for dividers.
    public enum DividerStyle: Int, Sendable {
        /// Uses a wide divider.
        case thick = 1
        /// Uses a narrow divider.
        case thin = 2
        /// Uses the pane splitter appearance.
        case paneSplitter = 3
    }

    private var pendingDividerStyle: NSSplitView.DividerStyle = .thick

    /// The appearance of the divider.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var dividerStyle: NSSplitView.DividerStyle {
        get {
            AtomicKitPending.note("NSSplitView.dividerStyle")
            return pendingDividerStyle
        }
        set {
            AtomicKitPending.note("NSSplitView.dividerStyle")
            pendingDividerStyle = newValue
        }
    }

    private var pendingIsVertical: Bool = false

    /// Whether dividers are vertical.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var isVertical: Bool {
        get {
            AtomicKitPending.note("NSSplitView.isVertical")
            return pendingIsVertical
        }
        set {
            AtomicKitPending.note("NSSplitView.isVertical")
            pendingIsVertical = newValue
        }
    }

    private weak var pendingDelegate: (any NSSplitViewDelegate)?

    /// The delegate for resizing and divider callbacks.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var delegate: (any NSSplitViewDelegate)? {
        get {
            AtomicKitPending.note("NSSplitView.delegate")
            return pendingDelegate
        }
        set {
            AtomicKitPending.note("NSSplitView.delegate")
            pendingDelegate = newValue
        }
    }

    /// The color used to draw a divider.
    ///
    /// - Note: Pending in AtomicKit: Returns clear.
    open var dividerColor: NSColor {
        AtomicKitPending.note("NSSplitView.dividerColor")
        return .clear
    }

    /// The width or height of a divider.
    ///
    /// - Note: Pending in AtomicKit: Returns zero.
    open var dividerThickness: AtomicGraphics.CGFloat {
        AtomicKitPending.note("NSSplitView.dividerThickness")
        return 0
    }

    /// Creates a split view in the specified frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes an empty view configuration.
    public override init(frame frameRect: NSRect) {
        AtomicKitPending.note("NSSplitView.init(frame:)")
        super.init(frame: frameRect)
    }

    /// Changes the position of a divider.
    ///
    /// - Note: Pending in AtomicKit: Requires pane layout.
    open func setPosition(_ position: AtomicGraphics.CGFloat, ofDividerAt dividerIndex: Int) {
        AtomicKitPending.note("NSSplitView.setPosition(_:ofDividerAt:)")
    }

    /// Draws a divider inside the specified rectangle.
    ///
    /// - Note: Pending in AtomicKit: Requires divider drawing.
    open func drawDivider(in rect: NSRect) {
        AtomicKitPending.note("NSSplitView.drawDivider(in:)")
    }
}
#endif
