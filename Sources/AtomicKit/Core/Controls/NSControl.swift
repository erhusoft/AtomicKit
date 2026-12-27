#if !canImport(AppKit)
import Foundation

/// La base de los controles de la interfaz: piezas que muestran valores de la app
/// (`AppKit.NSControl`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda su valor de texto; no dibuja
///   ni responde a teclado todavía.
open class NSControl: NSView {
    /// El texto que el control muestra o edita (`AppKit.NSControl.stringValue`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; el control no dibuja su
    ///   texto todavía.
    open var stringValue: String {
        get { AtomicKitPending.note("NSControl.stringValue"); return pendingStringValue }
        set {
            AtomicKitPending.note("NSControl.stringValue")
            pendingStringValue = newValue
        }
    }

    private var pendingStringValue = ""

    /// Crea el control en el rectángulo dado (`AppKit.NSControl.init(frame:)`).
    public override init(frame: NSRect) {
        super.init(frame: frame)
    }
}
#endif
