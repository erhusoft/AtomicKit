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

    private var pendingScrollerInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)

    /// Crea la vista de scroll en el rectángulo dado (`AppKit.NSScrollView.init(frame:)`).
    public override init(frame: NSRect) {
        super.init(frame: frame)
    }
}
#endif
