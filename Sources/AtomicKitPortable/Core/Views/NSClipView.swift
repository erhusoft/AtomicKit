#if !canImport(AppKit)
import Foundation

/// The viewport that shows part of a scroll view's document (`AppKit.NSClipView`).
///
/// Scrolling moves the origin of its bounds: the document keeps its frame, and what shows is the part of it under the
/// bounds. It clips what it holds to its bounds.
open class NSClipView: NSView {
    /// Whether the viewport takes its insets from the window (`AppKit.NSClipView.automaticallyAdjustsContentInsets`).
    /// Windows has no titlebar that covers the content, so there is nothing to take; the value is kept.
    open var automaticallyAdjustsContentInsets: Bool = true

    /// The margins around the document (`AppKit.NSClipView.contentInsets`). The document can scroll past its start by
    /// the top and left margins, and past its end by the bottom and right ones; a table at its start shows below the
    /// top one.
    open var contentInsets: NSEdgeInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0) {
        didSet {
            guard contentInsets != oldValue else { return }
            // A viewport at the start of its document stays at the start.
            if boundsOrigin.y == -oldValue.top { setBoundsOrigin(NSPoint(x: boundsOrigin.x, y: -contentInsets.top)) }
            if boundsOrigin.x == -oldValue.left { setBoundsOrigin(NSPoint(x: -contentInsets.left, y: boundsOrigin.y)) }
            (documentView as? NSTableView)?.tile()
        }
    }

    /// The view this one shows part of (`AppKit.NSClipView.documentView`).
    open var documentView: NSView? {
        didSet {
            guard documentView !== oldValue else { return }
            oldValue?.removeFromSuperview()
            if let documentView { addSubview(documentView) }
            setBoundsOrigin(NSPoint(x: -contentInsets.left, y: -contentInsets.top))
            (documentView as? NSTableView)?.tile()
        }
    }

    /// Whether the viewport paints its background color behind the document (`AppKit.NSClipView.drawsBackground`).
    open var drawsBackground: Bool = true

    /// The color painted behind the document (`AppKit.NSClipView.backgroundColor`).
    open var backgroundColor: NSColor = .controlBackgroundColor

    /// Creates the viewport at the given frame (`AppKit.NSClipView.init(frame:)`).
    public override init(frame frameRect: NSRect = .zero) {
        super.init(frame: frameRect)
        clipsToBounds = true
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSClipView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        clipsToBounds = true
    }

    /// The frame of the document, in the coordinates of the viewport (`AppKit.NSClipView.documentRect`).
    open var documentRect: NSRect { documentView?.frame ?? bounds }

    /// The part of the document that shows, in its own coordinates (`AppKit.NSClipView.documentVisibleRect`).
    open var documentVisibleRect: NSRect {
        guard let documentView else { return bounds }
        return documentView.convert(bounds, from: self)
    }

    /// Moves the origin of the bounds to `newOrigin`, as it is given (`AppKit.NSClipView.scroll(to:)`).
    open func scroll(to newOrigin: NSPoint) {
        setBoundsOrigin(newOrigin)
    }

    /// The bounds the viewport may take near `proposedBounds`: within the document and its margins
    /// (`AppKit.NSClipView.constrainBoundsRect(_:)`).
    open func constrainBoundsRect(_ proposedBounds: NSRect) -> NSRect {
        let document = documentRect
        let minX = document.minX - contentInsets.left, minY = document.minY - contentInsets.top
        let maxX = max(minX, document.maxX + contentInsets.right - proposedBounds.width)
        let maxY = max(minY, document.maxY + contentInsets.bottom - proposedBounds.height)
        return NSRect(x: min(max(proposedBounds.minX, minX), maxX), y: min(max(proposedBounds.minY, minY), maxY),
                      width: proposedBounds.width, height: proposedBounds.height)
    }

    open override func setBoundsOrigin(_ newOrigin: NSPoint) {
        guard newOrigin != boundsOrigin else { return }
        super.setBoundsOrigin(newOrigin)
        // What shows changed: the document places what it shows again, as a table puts its rows.
        documentView?.needsLayout = true
        (documentView as? NSTableView)?.visibleRectDidChange()
        (superview as? NSScrollView)?.reflectScrolledClipView(self)
    }

    open override func layout() {
        super.layout()
        (documentView as? NSTableView)?.tile()
    }

    open override func draw(_ dirtyRect: NSRect) {
        guard drawsBackground, backgroundColor.alphaComponent > 0, let context = drawingContext else { return }
        context.setFillColor(backgroundColor.cgColor)
        context.fill(bounds)
    }
}
#endif
