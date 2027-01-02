#if !canImport(AppKit)
import Foundation

/// A control for navigating the visible portion of content (`AppKit.NSScroller`).
///
/// The scroll view that owns it keeps it at its edge; it takes no room in the overlay style, as on the Mac.
open class NSScroller: NSControl {
    /// How scrollers show: over the content, or in a band of their own (`AppKit.NSScroller.Style`).
    public enum Style: Int, Sendable {
        /// A band of its own beside the content.
        case legacy = 0
        /// Thin, over the content, shown while it scrolls.
        case overlay = 1
    }

    /// The style the system prefers (`AppKit.NSScroller.preferredScrollerStyle`): overlay, as on a Mac with a
    /// trackpad.
    open class var preferredScrollerStyle: NSScroller.Style { .overlay }

    /// The width of a scroller of the given size and style (`AppKit.NSScroller.scrollerWidth(for:scrollerStyle:)`).
    open class func scrollerWidth(for controlSize: NSControl.ControlSize, scrollerStyle: NSScroller.Style) -> AtomicGraphics.CGFloat {
        switch (scrollerStyle, controlSize) {
        case (.legacy, .small), (.legacy, .mini): return 11
        case (.legacy, _): return 15
        case (.overlay, _): return 0
        }
    }

    /// The style of this scroller (`AppKit.NSScroller.scrollerStyle`).
    open var scrollerStyle: NSScroller.Style = NSScroller.preferredScrollerStyle

    /// The position of the knob, from 0 at the start to 1 at the end (`AppKit.NSScroller.doubleValue`).
    open var doubleValue: Double = 0

    /// The part of the content that shows, from 0 to 1 (`AppKit.NSScroller.knobProportion`).
    open var knobProportion: AtomicGraphics.CGFloat = 1

    /// Creates the control at the given frame (`AppKit.NSScroller.init(frame:)`).
    public override init(frame frameRect: NSRect = .zero) {
        super.init(frame: frameRect)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSScroller.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}
#endif
