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

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSSplitView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    /// Where each divider was put, along the axis of the split view.
    private var dividerPositions: [Int: AtomicGraphics.CGFloat] = [:]

    /// Puts a divider at `position`, along the axis of the split view (`AppKit.NSSplitView.setPosition(_:ofDividerAt:)`).
    ///
    /// - Note: Pending in AtomicKit: the position is kept, for what follows the dividers (the separators of a toolbar);
    ///   the panes are not laid out by it yet.
    open func setPosition(_ position: AtomicGraphics.CGFloat, ofDividerAt dividerIndex: Int) {
        dividerPositions[dividerIndex] = position
    }

    /// Where the dividers there are were put, from the left of the window (from the top, with dividers across). There
    /// is a divider between each two subviews.
    package var dividersInWindow: [Double] {
        (0..<max(0, subviews.count - 1)).compactMap { index in
            dividerPositions[index].map { position in
                isVertical ? convert(NSPoint(x: position, y: 0), to: nil).x : convert(NSPoint(x: 0, y: position), to: nil).y
            }
        }
    }

    /// Draws a divider inside the specified rectangle.
    ///
    /// - Note: Pending in AtomicKit: Requires divider drawing.
    open func drawDivider(in rect: NSRect) {
        AtomicKitPending.note("NSSplitView.drawDivider(in:)")
    }
}
#endif
