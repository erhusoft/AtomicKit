import Foundation
import AtomicGraphics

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

    /// The undo manager of the responder: that of the next one up the chain, as far as the window
    /// (`AppKit.NSResponder.undoManager`).
    open var undoManager: UndoManager? { nextResponder?.undoManager }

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
    /// The part of the view free from overlapping interface elements.
    ///
    /// - Note: Pending in AtomicKit: Returns the full view bounds.
    open var safeAreaRect: NSRect {
        AtomicKitPending.note("NSView.safeAreaRect")
        return bounds
    }

    /// The scroll view that contains this view (`AppKit.NSView.enclosingScrollView`).
    open var enclosingScrollView: NSScrollView? {
        var ancestor = superview
        while let view = ancestor {
            if let scrollView = view as? NSScrollView { return scrollView }
            ancestor = view.superview
        }
        return nil
    }

    /// Declares the pasteboard types this view takes as drops (`AppKit.NSView.registerForDraggedTypes(_:)`).
    ///
    /// - Note: Pending in AtomicKit: on Windows a drag goes to the view under it that registered types, whatever it
    ///   carries; the types are not matched with what is dragged yet.
    open func registerForDraggedTypes(_ newTypes: [NSPasteboard.PasteboardType]) {
        for type in newTypes where !registeredDraggedTypes.contains(type) { registeredDraggedTypes.append(type) }
        draggedTypesDidChange()
    }

    /// Takes away the types this view takes as drops (`AppKit.NSView.unregisterDraggedTypes()`).
    open func unregisterDraggedTypes() {
        guard !registeredDraggedTypes.isEmpty else { return }
        registeredDraggedTypes = []
        draggedTypesDidChange()
    }

    private func draggedTypesDidChange() {
        #if os(Windows)
        if let window { NSWindow.platform?.draggedTypesDidChange(in: window) }
        #endif
    }

    // MARK: Accessibility

    /// The elements of accessibility this view holds, such as the parts of what it draws
    /// (`AppKit.NSView.accessibilityChildren()`).
    open func accessibilityChildren() -> [Any]? { accessibilityChildrenStorage }

    open func setAccessibilityChildren(_ children: [Any]?) {
        accessibilityChildrenStorage = children
        #if os(Windows)
        if let window, window.contentView === self { NSWindow.platform?.accessibilityDidChange(in: window) }
        #endif
    }

    // MARK: NSDraggingDestination

    /// A drag came over the view: returns what would be done with it (`AppKit.NSDraggingDestination`).
    open func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation { [] }

    /// A drag moves over the view: returns what would be done with it.
    open func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation { draggingEntered(sender) }

    /// The drag left the view, or ended elsewhere.
    open func draggingExited(_ sender: (any NSDraggingInfo)?) {}

    /// The drag is let go over the view: returns whether it goes on to `performDragOperation(_:)`.
    open func prepareForDragOperation(_ sender: any NSDraggingInfo) -> Bool { true }

    /// Takes what is dropped: returns whether it was taken.
    open func performDragOperation(_ sender: any NSDraggingInfo) -> Bool { false }

    /// The drop is over.
    open func concludeDragOperation(_ sender: (any NSDraggingInfo)?) {}

    /// Scrolls so the point aligns with the visible origin.
    ///
    /// - Note: Pending in AtomicKit: Requires a scrolling container.
    open func scroll(_ point: NSPoint) {
        AtomicKitPending.note("NSView.scroll(_:)")
    }
#endif

    #if !canImport(AppKit)
    var attachedGestureRecognizers: [NSGestureRecognizer] = []
    /// The pasteboard types the view takes as drops (`AppKit.NSView.registeredDraggedTypes`).
    public internal(set) var registeredDraggedTypes: [NSPasteboard.PasteboardType] = []
    var accessibilityChildrenStorage: [Any]?
    #endif

    public typealias ToolTipTag = Int
    /// Cursor to show when the pointer is at `point` (view coordinates, top-left origin).
    open func cursorStyle(at point: NSPoint) -> NSCursorStyle { .arrow }

    /// The view that holds this one. It is `nil` for the content view of a window and for an item of its toolbar, whose
    /// frames are in the coordinates of the window (`AppKit.NSView.superview`).
    public private(set) weak var superview: NSView?

    public var frame: NSRect {
        didSet {
            guard frame != oldValue else { return }
            // A change of frame asks for layout, as the system does — of the view, and of whoever holds it. A change
            // of size lays this one out at once, as it always has here.
            needsLayout = true
            if frame.size != oldValue.size {
                layout()
            }
        }
    }
    public var bounds: NSRect { NSRect(origin: .zero, size: frame.size) }
    /// The views this one holds, back to front. Whoever assigns them keeps the hierarchy: what came out is untied,
    /// and what came in is tied to this view, its window and its responder chain.
    public var subviews: [NSView] = [] {
        didSet {
            for view in oldValue where !subviews.contains(where: { $0 === view }) {
                view.superview = nil
                view.nextResponder = nil
                let hadWindow = view.window != nil
                if hadWindow { view.window = nil }
                view.viewDidMoveToSuperview()
                if hadWindow { view.viewDidMoveToWindow() }
            }
            for view in subviews where view.superview !== self {
                if let previous = view.superview {
                    previous.subviews.removeAll { $0 === view }
                }
                view.superview = self
                view.nextResponder = self
                view.window = window
                view.viewDidMoveToSuperview()
                view.viewDidMoveToWindow()
            }
            needsDisplay = true
        }
    }
    public weak var window: NSWindow? {
        didSet {
            #if !canImport(AppKit)
            guard oldValue !== window else { return }
            for subview in subviews { subview.window = window }
            #endif
        }
    }
    // Pending AppKit members: storage so that what an app writes can be read back.
    var pendingTranslatesAutoresizingMaskIntoConstraints = true

    public init(frame: NSRect = .zero) {
        self.frame = frame
        super.init()
    }

    // MARK: Hierarchy

    /// Whether the view is not drawn and takes no events, nor are its subviews (`AppKit.NSView.isHidden`).
    open var isHidden: Bool = false {
        didSet {
            guard isHidden != oldValue else { return }
            needsDisplay = true
        }
    }

    /// Whether what the view holds is shown only inside its bounds, as what the view itself draws is, as the system
    /// does (`AppKit.NSView.clipsToBounds`).
    open var clipsToBounds: Bool = false {
        didSet {
            guard clipsToBounds != oldValue else { return }
            needsDisplay = true
        }
    }

    /// The opacity of the view: what it draws, and what its subviews draw, goes as one group with it
    /// (`AppKit.NSView.alphaValue`).
    open var alphaValue: AtomicGraphics.CGFloat = 1 {
        didSet {
            guard alphaValue != oldValue else { return }
            needsDisplay = true
        }
    }

    /// Puts `view` over the other subviews, out of the view that held it if there was one
    /// (`AppKit.NSView.addSubview(_:)`). Assigning `subviews` ties it in.
    open func addSubview(_ view: NSView) {
        view.removeFromSuperview()
        subviews.append(view)
    }

    /// Takes the view out of the view that holds it (`AppKit.NSView.removeFromSuperview()`).
    open func removeFromSuperview() {
        guard let superview else { return }
        superview.subviews.removeAll { $0 === self }   // its `subviews` unties this view
    }

    /// Whether the view is `view` or lies somewhere inside it (`AppKit.NSView.isDescendant(of:)`).
    open func isDescendant(of view: NSView) -> Bool {
        var ancestor: NSView? = self
        while let current = ancestor {
            if current === view { return true }
            ancestor = current.superview
        }
        return false
    }

    /// The frame of the view where the window draws it: inside the frame of its superview or, when it has none, its
    /// own, as the content view of a window and an item of its toolbar have their frames in the coordinates of the
    /// window.
    package var frameInWindow: NSRect {
        guard let superview else { return frame }
        return NSRect(x: superview.frameInWindow.minX + frame.minX, y: superview.frameInWindow.minY + frame.minY,
                      width: frame.width, height: frame.height)
    }

    // MARK: Geometry

    /// The part of the view that shows (`AppKit.NSView.visibleRect`): its bounds, less what the views that hold it
    /// keep outside their own bounds because they clip.
    open var visibleRect: NSRect {
        guard let superview, superview.clipsToBounds else { return bounds }
        let shown = superview.visibleRect
        let inBounds = NSRect(x: shown.minX - frame.minX, y: shown.minY - frame.minY, width: shown.width, height: shown.height)
        let x = max(bounds.minX, inBounds.minX), y = max(bounds.minY, inBounds.minY)
        return NSRect(x: x, y: y,
                      width: max(0, min(bounds.maxX, inBounds.maxX) - x),
                      height: max(0, min(bounds.maxY, inBounds.maxY) - y))
    }

    /// The view under `point`: this one, or the last of its subviews that holds it; `nil` when none does, or when
    /// this one is hidden. `point` is in the coordinates of the superview, as the frame is
    /// (`AppKit.NSView.hitTest(_:)`).
    open func hitTest(_ point: NSPoint) -> NSView? {
        let local = NSPoint(x: point.x - frame.minX, y: point.y - frame.minY)
        guard !isHidden, bounds.contains(local) else { return nil }
        for subview in subviews.reversed() {
            if let hit = subview.hitTest(local) { return hit }
        }
        return self
    }

    /// Where `point` of `view` is in this view. With `nil`, the point is where the window draws it
    /// (`AppKit.NSView.convert(_:from:)`).
    open func convert(_ point: NSPoint, from view: NSView?) -> NSPoint {
        let fromX = view?.frameInWindow.minX ?? 0, fromY = view?.frameInWindow.minY ?? 0
        return NSPoint(x: point.x + fromX - frameInWindow.minX, y: point.y + fromY - frameInWindow.minY)
    }

    /// Where `point` of this view is in `view`. With `nil`, it is where the window draws it
    /// (`AppKit.NSView.convert(_:to:)`).
    open func convert(_ point: NSPoint, to view: NSView?) -> NSPoint {
        guard let view else { return NSPoint(x: point.x + frameInWindow.minX, y: point.y + frameInWindow.minY) }
        return view.convert(point, from: self)
    }

    /// Where `rect` of `view` is in this view. With `nil`, `rect` is where the window draws it
    /// (`AppKit.NSView.convert(_:from:)`).
    open func convert(_ rect: NSRect, from view: NSView?) -> NSRect {
        NSRect(origin: convert(rect.origin, from: view), size: rect.size)
    }

    /// Where `rect` of this view is in `view`. With `nil`, it is where the window draws it
    /// (`AppKit.NSView.convert(_:to:)`).
    open func convert(_ rect: NSRect, to view: NSView?) -> NSRect {
        NSRect(origin: convert(rect.origin, to: view), size: rect.size)
    }

    // MARK: Layout

    /// Whether this view itself has to be laid out.
    private var layoutPending = false
    /// How many views of this subtree, this one left out, wait for layout. Kept as a count so that asking whether
    /// there is layout to do is not a walk of the whole subtree.
    private var pendingInSubtree = 0

    /// Whether the view, or one of its subviews, has to be laid out before it is drawn again
    /// (`AppKit.NSView.needsLayout`). Marking it marks the views that hold it as well, as the system does.
    open var needsLayout: Bool {
        get { layoutPending || pendingInSubtree > 0 }
        set {
            guard newValue != layoutPending else { return }
            layoutPending = newValue
            var ancestor = superview
            while let view = ancestor {
                view.pendingInSubtree += newValue ? 1 : -1
                ancestor = view.superview
            }
        }
    }

    /// Lays out the view and its subviews that have to be (`AppKit.NSView.layoutSubtreeIfNeeded()`). It walks the
    /// views that have something waiting, and nothing else.
    open func layoutSubtreeIfNeeded() {
        guard needsLayout else { return }
        if layoutPending {
            needsLayout = false   // lets the views that hold it know this one is done
            layout()
        }
        for subview in subviews where subview.needsLayout {
            subview.layoutSubtreeIfNeeded()
        }
    }

    /// Performs layout pass of this view and subviews (`AppKit.NSView.layout`).
    open func layout() {}

    // MARK: Drawing

    /// Draws the content of the view.
    ///
    /// What it draws with `drawingContext` is in the coordinates of its bounds. A view that draws in the target of its
    /// window by itself draws where the window puts it: a view that has a superview is drawn in its own coordinates,
    /// and one that has none, as the content view of a window, in the coordinates of the window.
    open func draw(_ dirtyRect: NSRect) {}

    /// The context of AtomicGraphics with which `draw` paints, while the drawing lasts. Its commands are in the
    /// coordinates of the view: `display(_:in:)` puts it here, and takes it away when the drawing is over, drawing the
    /// commands where the view is.
    public weak var drawingContext: AtomicGraphics.CGContext?

    /// Draws the view, and over it what it holds, in `target` (`AppKit.NSView.display()`). A hidden view is not drawn,
    /// nor is what it holds; what a view draws, with its subviews, goes as one group at its opacity; and a view that
    /// clips shows what it draws, with what it holds, inside its bounds only.
    ///
    /// `dirtyRect` is in the coordinates of whoever calls: those of the window for a view nothing holds, which draws
    /// at its frame there, and the own ones for what a superview draws, which has the target moved to its frame
    /// already.
    public func display(_ dirtyRect: NSRect, in target: any D2DRenderTargetBackend) {
        display(dirtyRect, in: target, moved: superview != nil)
    }

    private func display(_ dirtyRect: NSRect, in target: any D2DRenderTargetBackend, moved: Bool) {
        guard !isHidden else { return }
        // The clip of a view nothing holds is its frame, for it draws in the coordinates of the window; the one of a
        // view a superview draws is its bounds, in the coordinates the target draws in already.
        let clipped = clipsToBounds
        if clipped { target.pushClip(rect: moved ? bounds : frame) }
        let group = alphaValue < 1
        if group { target.pushOpacity(alphaValue) }
        drawContent(dirtyRect, in: target, moved: moved)
        for subview in subviews where !subview.isHidden {
            // One that nothing holds draws at its frame, and holds its subviews from there; one that a superview
            // draws has the target at its frame already, and holds its subviews from the origin.
            let base = moved ? NSPoint(x: 0, y: 0) : NSPoint(x: frame.minX, y: frame.minY)
            target.pushTranslation(dx: base.x + subview.frame.minX, dy: base.y + subview.frame.minY)
            subview.display(subview.visibleRect, in: target, moved: true)
            target.popTranslation()
        }
        if group { target.popOpacity() }
        if clipped { target.popClip() }
    }

    /// Calls `draw`, and draws what it recorded in `drawingContext` where the view is. `moved` says whether the target
    /// already draws in the coordinates of the view; when it does not, they are those of the window, moved by the
    /// frame of the view.
    private func drawContent(_ dirtyRect: NSRect, in target: any D2DRenderTargetBackend, moved: Bool) {
        let context = AtomicGraphics.CGContext(bounds: bounds)
        drawingContext = context
        draw(dirtyRect)
        drawingContext = nil
        let commands = context.drawingCommands
        guard !commands.isEmpty else { return }
        if moved {
            target.execute(commands: commands)
        } else {
            target.pushTranslation(dx: frame.minX, dy: frame.minY)
            target.execute(commands: commands)
            target.popTranslation()
        }
    }

    /// Marks the view as needing display, requesting a window redraw (`AppKit.NSView.needsDisplay`).
    open var needsDisplay: Bool {
        get { false }
        set {
            if newValue {
                #if os(Windows)
                window?.setNeedsDisplayForContent()
                #elseif canImport(Darwin)
                window?.macBridge?.renderToNativeLayer()
                #endif
            }
        }
    }

    /// Informs the view that its window changed (`AppKit.NSView.viewDidMoveToWindow`).
    open func viewDidMoveToWindow() {}

    /// Informs the view that it was added to or taken out of a superview (`AppKit.NSView.viewDidMoveToSuperview`).
    open func viewDidMoveToSuperview() {}

    #if os(Windows)
    /// Windows changed from light to dark, or back.
    open func viewDidChangeEffectiveAppearance() {}
    #endif

    open var isFlipped: Bool { false }
    open var fittingSize: NSSize { frame.size }
}

