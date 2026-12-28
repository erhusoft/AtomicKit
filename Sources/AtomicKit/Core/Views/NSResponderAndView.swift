import Foundation
import AtomicGraphics
#if canImport(WinSDK)
import WinSDK
#endif

// MARK: - Responder & Event Handling Pipeline

/// Base responder for handling user events (`AppKit.NSResponder`).
@MainActor @preconcurrency
open class NSResponder {
#if !canImport(AppKit)
    private var pendingMenu: NSMenu?

    /// The contextual menu associated with the responder.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var menu: NSMenu? {
        get {
            AtomicKitPending.note("NSResponder.menu")
            return pendingMenu
        }
        set {
            AtomicKitPending.note("NSResponder.menu")
            pendingMenu = newValue
        }
    }

    /// Whether the responder can receive keyboard focus.
    open var acceptsFirstResponder: Bool { false }

    /// Returns whether the responder agrees to receive focus.
    open func becomeFirstResponder() -> Bool { true }

    /// Returns whether the responder agrees to relinquish focus.
    open func resignFirstResponder() -> Bool { true }

    /// Attempts an action on this receiver, then follows ``nextResponder``.
    @discardableResult
    open func tryToPerform(_ action: Selector, with object: Any?) -> Bool {
        NSApp.actionDispatcher.send(
            action.rawValue, to: nil, from: object,
            candidates: ActionDispatcher.chain(startingAt: self, next: { ($0 as? NSResponder)?.nextResponder })
        )
    }

    /// Scrolls the current selection to the center of the view.
    ///
    /// - Note: Pending in AtomicKit: Requires text selection, scrolling and Swift action dispatch.
    open func centerSelectionInVisibleArea(_ sender: Any?) {
        AtomicKitPending.note("NSResponder.centerSelectionInVisibleArea(_:)")
    }

    /// Handles a keyboard shortcut delivered to the responder.
    ///
    /// - Note: Pending in AtomicKit: Returns false. Dispatching shortcuts requires a Swift action dispatch mechanism.
    open func performKeyEquivalent(with event: NSEvent) -> Bool {
        AtomicKitPending.note("NSResponder.performKeyEquivalent(with:)")
        return false
    }
#endif

    public weak var nextResponder: NSResponder?

    public init() {}

    open func mouseDown(with event: NSEvent) {
        nextResponder?.mouseDown(with: event)
    }

    open func mouseUp(with event: NSEvent) {
        nextResponder?.mouseUp(with: event)
    }

    open func mouseMoved(with event: NSEvent) {
        nextResponder?.mouseMoved(with: event)
    }

    open func mouseDragged(with event: NSEvent) {
        nextResponder?.mouseDragged(with: event)
    }

    open func scrollWheel(with event: NSEvent) {
        nextResponder?.scrollWheel(with: event)
    }

    open func keyDown(with event: NSEvent) {
        nextResponder?.keyDown(with: event)
    }

    open func keyUp(with event: NSEvent) {
        nextResponder?.keyUp(with: event)
    }

    #if os(Windows)
    open func rightMouseDown(with event: NSEvent) {
        nextResponder?.rightMouseDown(with: event)
    }

    open func mouseExited(with event: NSEvent) {
        nextResponder?.mouseExited(with: event)
    }
    #endif
}

/// Mouse cursor shapes a view can request while the pointer hovers over it.
public enum NSCursorStyle: Equatable, Hashable, Sendable {
    case arrow
    case pointingHand
    case iBeam
    case resizeLeftRight
    case resizeUpDown
    case openHand
    case closedHand
    case crosshair
}

/// A view element inside a window hierarchy (`AppKit.NSView`).
open class NSView: NSResponder {
#if !canImport(AppKit)
    private var pendingClipsToBounds: Bool = false

    /// Whether the view clips drawing at its bounds.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var clipsToBounds: Bool {
        get {
            AtomicKitPending.note("NSView.clipsToBounds")
            return pendingClipsToBounds
        }
        set {
            AtomicKitPending.note("NSView.clipsToBounds")
            pendingClipsToBounds = newValue
        }
    }

    /// The part of the view exposed in its containing window.
    ///
    /// - Note: Pending in AtomicKit: Returns the full view bounds.
    open var visibleRect: NSRect {
        AtomicKitPending.note("NSView.visibleRect")
        return bounds
    }

    private var pendingAlphaValue: AtomicGraphics.CGFloat = 1

    /// The transparency applied to the view.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var alphaValue: AtomicGraphics.CGFloat {
        get {
            AtomicKitPending.note("NSView.alphaValue")
            return pendingAlphaValue
        }
        set {
            AtomicKitPending.note("NSView.alphaValue")
            pendingAlphaValue = newValue
        }
    }

    /// The part of the view free from overlapping interface elements.
    ///
    /// - Note: Pending in AtomicKit: Returns the full view bounds.
    open var safeAreaRect: NSRect {
        AtomicKitPending.note("NSView.safeAreaRect")
        return bounds
    }

    /// The scroll view that contains this view.
    ///
    /// - Note: Pending in AtomicKit: Returns nil.
    open var enclosingScrollView: NSScrollView? {
        AtomicKitPending.note("NSView.enclosingScrollView")
        return nil
    }

    /// Declares the pasteboard types accepted as drops.
    ///
    /// - Note: Pending in AtomicKit: Requires view drop registration.
    open func registerForDraggedTypes(_ newTypes: [NSPasteboard.PasteboardType]) {
        AtomicKitPending.note("NSView.registerForDraggedTypes(_:)")
    }

    /// Performs pending layout for the view and its descendants.
    ///
    /// - Note: Pending in AtomicKit: Requires layout invalidation tracking.
    open func layoutSubtreeIfNeeded() {
        AtomicKitPending.note("NSView.layoutSubtreeIfNeeded()")
    }

    /// Scrolls so the point aligns with the visible origin.
    ///
    /// - Note: Pending in AtomicKit: Requires a scrolling container.
    open func scroll(_ point: NSPoint) {
        AtomicKitPending.note("NSView.scroll(_:)")
    }
#endif

    #if !canImport(AppKit)
    var attachedGestureRecognizers: [NSGestureRecognizer] = []
    #endif

    public typealias ToolTipTag = Int
    /// Cursor to show when the pointer is at `point` (view coordinates, top-left origin).
    open func cursorStyle(at point: NSPoint) -> NSCursorStyle { .arrow }
    public var frame: NSRect {
        didSet {
            if frame.size != oldValue.size {
                layout()
            }
        }
    }
    public var bounds: NSRect { NSRect(origin: .zero, size: frame.size) }
    public var subviews: [NSView] = []
    public weak var window: NSWindow? {
        didSet {
            #if !canImport(AppKit)
            guard oldValue !== window else { return }
            for subview in subviews { subview.window = window }
            #endif
        }
    }
    // Pending AppKit members: storage so that what an app writes can be read back.
    var pendingIsHidden = false
    var pendingTranslatesAutoresizingMaskIntoConstraints = true

    public init(frame: NSRect = .zero) {
        self.frame = frame
        super.init()
    }

    /// Performs layout pass of this view and subviews (`AppKit.NSView.layout`).
    open func layout() {}

    open func draw(_ dirtyRect: NSRect) {}

    open func addSubview(_ view: NSView) {
        subviews.append(view)
        view.window = self.window
        view.nextResponder = self
        view.viewDidMoveToWindow()
    }

    /// Marks the view as needing display, requesting a window redraw (`AppKit.NSView.needsDisplay`).
    open var needsDisplay: Bool {
        get { false }
        set {
            if newValue {
                #if canImport(WinSDK)
                if let window, window.isPopoverWindow {
                    window.setNeedsPopoverDisplay()
                } else if let hwnd = window?.hwnd {
                    InvalidateRect(hwnd, nil, false)
                }
                #elseif canImport(Darwin)
                window?.macBridge?.renderToNativeLayer()
                #endif
            }
        }
    }

    /// Converts a point from window coordinates to view local coordinates.
    open func convert(_ point: NSPoint, from view: NSView?) -> NSPoint {
        NSPoint(x: point.x - frame.origin.x, y: point.y - frame.origin.y)
    }

    /// Informs the view that its window changed (`AppKit.NSView.viewDidMoveToWindow`).
    open func viewDidMoveToWindow() {}

    /// Informs the view that it was added to a superview (`AppKit.NSView.viewDidMoveToSuperview`).
    open func viewDidMoveToSuperview() {}

    #if os(Windows)
    /// Windows changed from light to dark, or back.
    open func viewDidChangeEffectiveAppearance() {}
    #endif

    open var isFlipped: Bool { false }
    open var fittingSize: NSSize { frame.size }

    #if os(Windows)
    /// The context of AtomicGraphics with which `draw` paints into the window of the hosting view, while the drawing
    /// lasts. Its commands are in the coordinates of the view: the hosting view puts it here, and takes it away when
    /// the drawing is over, translating its commands to where the view is.
    public weak var drawingContext: AtomicGraphics.CGContext?
    #endif
}

