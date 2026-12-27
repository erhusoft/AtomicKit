#if !canImport(AppKit)
import Foundation

/// Un botón de la interfaz (`AppKit.NSButton`).
///
/// - Note: Pending in AtomicKit: el tipo existe para completar las firmas que lo piden
///   (como `NSWindow.standardWindowButton(_:)`, que devuelve `nil`); no dibuja ni
///   responde a pulsaciones todavía.
open class NSButton: NSView {
    private var pendingTitle: String = ""
    var pendingHasDestructiveAction = false

    /// El título que el botón muestra (`AppKit.NSButton.title`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; el botón no dibuja su
    ///   título todavía.
    open var title: String {
        get { AtomicKitPending.note("NSButton.title"); return pendingTitle }
        set {
            AtomicKitPending.note("NSButton.title")
            pendingTitle = newValue
        }
    }

    /// Crea un botón vacío en el rectángulo dado (`AppKit.NSButton.init(frame:)`).
    public override init(frame: NSRect) {
        self.pendingTitle = ""
        super.init(frame: frame)
    }
}
#endif
