#if !canImport(AppKit)
import Foundation

/// Los márgenes de una vista por cada lado (`AppKit.NSEdgeInsets`).
///
/// - Note: Pending in AtomicKit: se puede crear, guardar y comparar; ninguna pieza lo
///   aplica todavía.
public struct NSEdgeInsets: Equatable, Sendable {
    /// El margen superior.
    public var top: Double
    /// El margen izquierdo.
    public var left: Double
    /// El margen inferior.
    public var bottom: Double
    /// El margen derecho.
    public var right: Double

    /// Crea márgenes con los valores dados (`AppKit.NSEdgeInsets.init(top:left:bottom:right:)`).
    public init(top: Double, left: Double, bottom: Double, right: Double) {
        self.top = top
        self.left = left
        self.bottom = bottom
        self.right = right
    }

    /// Insets of zero on every side (`AppKit.NSEdgeInsets.init()`).
    public init() {
        self.init(top: 0, left: 0, bottom: 0, right: 0)
    }
}

/// A view that shows part of a larger document, and scrolls it (`AppKit.NSScrollView`).
///
/// Its ``contentView`` fills it and shows part of the ``documentView``; the wheel moves what shows. Scrollers take no
/// room in the overlay style, as on the Mac.
open class NSScrollView: NSView {
    /// The margins around the scrollers (`AppKit.NSScrollView.scrollerInsets`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; no mueve las barras
    ///   todavía.
    open var scrollerInsets: NSEdgeInsets {
        get { AtomicKitPending.note("NSScrollView.scrollerInsets"); return pendingScrollerInsets }
        set {
            AtomicKitPending.note("NSScrollView.scrollerInsets")
            pendingScrollerInsets = newValue
        }
    }

    /// Whether the scroll view has a vertical scroller (`AppKit.NSScrollView.hasVerticalScroller`). Turning it on makes
    /// one, as AppKit does.
    open var hasVerticalScroller: Bool = false {
        didSet {
            if hasVerticalScroller, verticalScroller == nil { verticalScroller = NSScroller(frame: .zero) }
            tile()
        }
    }

    /// Whether the scroll view has a horizontal scroller (`AppKit.NSScrollView.hasHorizontalScroller`).
    open var hasHorizontalScroller: Bool = false {
        didSet {
            if hasHorizontalScroller, horizontalScroller == nil { horizontalScroller = NSScroller(frame: .zero) }
            tile()
        }
    }

    /// The control for vertical scrolling (`AppKit.NSScrollView.verticalScroller`).
    open var verticalScroller: NSScroller?

    /// The control for horizontal scrolling (`AppKit.NSScrollView.horizontalScroller`).
    open var horizontalScroller: NSScroller?

    /// Whether the scrollers hide when there is nothing to scroll (`AppKit.NSScrollView.autohidesScrollers`).
    open var autohidesScrollers: Bool = false

    /// How the scrollers show (`AppKit.NSScrollView.scrollerStyle`). In the legacy style a vertical scroller takes a
    /// band at the right edge.
    open var scrollerStyle: NSScroller.Style = NSScroller.preferredScrollerStyle {
        didSet {
            verticalScroller?.scrollerStyle = scrollerStyle
            horizontalScroller?.scrollerStyle = scrollerStyle
            tile()
        }
    }

    /// How far one line of the wheel scrolls (`AppKit.NSScrollView.verticalLineScroll`).
    open var verticalLineScroll: AtomicGraphics.CGFloat = 10

    /// How far one line of the wheel scrolls sideways (`AppKit.NSScrollView.horizontalLineScroll`).
    open var horizontalLineScroll: AtomicGraphics.CGFloat = 10

    /// The document shown in the scroll view (`AppKit.NSScrollView.documentView`); it lives in the content view.
    open var documentView: NSView? {
        get { contentView.documentView }
        set { contentView.documentView = newValue }
    }

    /// The viewport of the scroll view (`AppKit.NSScrollView.contentView`), which fills it.
    open var contentView: NSClipView = NSClipView(frame: .zero) {
        didSet {
            guard contentView !== oldValue else { return }
            let document = oldValue.documentView
            oldValue.documentView = nil
            oldValue.removeFromSuperview()
            addSubview(contentView)
            if contentView.documentView == nil { contentView.documentView = document }
            tile()
        }
    }

    /// Whether the scroll view paints a background (`AppKit.NSScrollView.drawsBackground`): its content view does.
    open var drawsBackground: Bool {
        get { contentView.drawsBackground }
        set { contentView.drawsBackground = newValue }
    }

    /// The color behind the document (`AppKit.NSScrollView.backgroundColor`): that of its content view.
    open var backgroundColor: NSColor {
        get { contentView.backgroundColor }
        set { contentView.backgroundColor = newValue }
    }

    /// The part of the document that shows, in its coordinates (`AppKit.NSScrollView.documentVisibleRect`).
    open var documentVisibleRect: NSRect { contentView.documentVisibleRect }

    /// The size of the content view (`AppKit.NSScrollView.contentSize`).
    open var contentSize: NSSize { contentView.frame.size }

    private var pendingScrollerInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)

    /// Creates the scroll view at the given frame (`AppKit.NSScrollView.init(frame:)`).
    public override init(frame: NSRect = .zero) {
        super.init(frame: frame)
        addSubview(contentView)
        tile()
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSScrollView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        addSubview(contentView)
        tile()
    }

    /// Places the content view and the scrollers (`AppKit.NSScrollView.tile()`). The content view fills the scroll
    /// view, less the band of a legacy vertical scroller.
    open func tile() {
        var place = bounds
        if hasVerticalScroller, scrollerStyle == .legacy, !(autohidesScrollers && !documentOverflows) {
            let width = NSScroller.scrollerWidth(for: verticalScroller?.controlSize ?? .regular, scrollerStyle: .legacy)
            place.size.width = max(0, place.width - width)
        }
        if contentView.frame != place { contentView.frame = place }
        (contentView.documentView as? NSTableView)?.tile()
        reflectScrolledClipView(contentView)
    }

    /// Whether the document is taller than what shows.
    private var documentOverflows: Bool {
        guard let document = contentView.documentView else { return false }
        return document.frame.height > contentView.frame.height
    }

    /// Brings the scrollers in line with where the viewport is (`AppKit.NSScrollView.reflectScrolledClipView(_:)`).
    open func reflectScrolledClipView(_ clipView: NSClipView) {
        guard clipView === contentView, let verticalScroller else { return }
        let document = clipView.documentRect.height + clipView.contentInsets.top + clipView.contentInsets.bottom
        let shown = clipView.bounds.height
        verticalScroller.knobProportion = document > 0 ? min(1, shown / document) : 1
        let travel = document - shown
        verticalScroller.doubleValue = travel > 0 ? min(1, max(0, (clipView.bounds.minY + clipView.contentInsets.top) / travel)) : 0
    }

    open override func layout() {
        super.layout()
        tile()
    }

    /// Scrolls with the wheel (`AppKit.NSScrollView.scrollWheel(with:)`): a notch of a mouse wheel is a few lines,
    /// and the viewport stays within the document.
    open override func scrollWheel(with event: NSEvent) {
        #if os(Windows)
        let precise = event.hasPreciseScrollingDeltas
        let dy = event.scrollingDeltaY, dx = event.scrollingDeltaX
        #else
        let precise = false
        let dy = event.deltaY, dx = event.deltaX
        #endif
        guard dx != 0 || dy != 0 else { return super.scrollWheel(with: event) }
        // A mouse wheel counts lines; a notch moves four of them, near what the Mac does with a wheel.
        let lines: AtomicGraphics.CGFloat = precise ? 1 : 4
        let step = NSPoint(x: precise ? dx : dx * horizontalLineScroll * lines,
                           y: precise ? dy : dy * verticalLineScroll * lines)
        let origin = contentView.bounds.origin
        let proposed = NSRect(x: hasHorizontalScroller ? origin.x - step.x : origin.x, y: origin.y - step.y,
                              width: contentView.bounds.width, height: contentView.bounds.height)
        let constrained = contentView.constrainBoundsRect(proposed)
        guard constrained.origin != origin else { return }
        contentView.scroll(to: constrained.origin)
    }
}
#endif
