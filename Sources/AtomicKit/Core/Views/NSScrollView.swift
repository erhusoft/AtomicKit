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
}

/// Una vista que muestra una parte de un contenido más grande, con barras para moverse
/// (`AppKit.NSScrollView`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda sus propiedades; no dibuja
///   barras ni hace mover el contenido todavía.
open class NSScrollView: NSView {
    /// Los márgenes alrededor de las barras de movimiento
    /// (`AppKit.NSScrollView.scrollerInsets`).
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

    private var pendingHasVerticalScroller: Bool = false

    /// Whether to display a vertical scroller.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var hasVerticalScroller: Bool {
        get {
            AtomicKitPending.note("NSScrollView.hasVerticalScroller")
            return pendingHasVerticalScroller
        }
        set {
            AtomicKitPending.note("NSScrollView.hasVerticalScroller")
            pendingHasVerticalScroller = newValue
        }
    }

    private var pendingVerticalScroller: NSScroller?

    /// The control for vertical scrolling.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var verticalScroller: NSScroller? {
        get {
            AtomicKitPending.note("NSScrollView.verticalScroller")
            return pendingVerticalScroller
        }
        set {
            AtomicKitPending.note("NSScrollView.verticalScroller")
            pendingVerticalScroller = newValue
        }
    }

    private var pendingDocumentView: NSView?

    /// The document shown in the scroll view.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var documentView: NSView? {
        get {
            AtomicKitPending.note("NSScrollView.documentView")
            return pendingDocumentView
        }
        set {
            AtomicKitPending.note("NSScrollView.documentView")
            pendingDocumentView = newValue
        }
    }

    private var pendingContentView: NSClipView = NSClipView(frame: .zero)

    /// The viewport of the scroll view.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var contentView: NSClipView {
        get {
            AtomicKitPending.note("NSScrollView.contentView")
            return pendingContentView
        }
        set {
            AtomicKitPending.note("NSScrollView.contentView")
            pendingContentView = newValue
        }
    }

    private var pendingDrawsBackground: Bool = true

    /// Whether the scroll view paints a background.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var drawsBackground: Bool {
        get {
            AtomicKitPending.note("NSScrollView.drawsBackground")
            return pendingDrawsBackground
        }
        set {
            AtomicKitPending.note("NSScrollView.drawsBackground")
            pendingDrawsBackground = newValue
        }
    }

    private var pendingScrollerInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)

    /// Crea la vista de scroll en el rectángulo dado (`AppKit.NSScrollView.init(frame:)`).
    public override init(frame: NSRect = .zero) {
        super.init(frame: frame)
    }
}
#endif
