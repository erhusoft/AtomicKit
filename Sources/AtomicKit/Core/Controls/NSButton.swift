#if !canImport(AppKit)
import Foundation

/// Un botón de la interfaz (`AppKit.NSButton`).
///
/// - Note: Pending in AtomicKit: el tipo existe para completar las firmas que lo piden
///   (como `NSWindow.standardWindowButton(_:)`, que devuelve `nil`); no dibuja ni
///   responde a pulsaciones todavía.
open class NSButton: NSControl {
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

    private var pendingIsBordered: Bool = true

    /// Whether the button displays a border.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var isBordered: Bool {
        get {
            AtomicKitPending.note("NSButton.isBordered")
            return pendingIsBordered
        }
        set {
            AtomicKitPending.note("NSButton.isBordered")
            pendingIsBordered = newValue
        }
    }

    private var pendingContentTintColor: NSColor?

    /// The optional tint applied to the button contents.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var contentTintColor: NSColor? {
        get {
            AtomicKitPending.note("NSButton.contentTintColor")
            return pendingContentTintColor
        }
        set {
            AtomicKitPending.note("NSButton.contentTintColor")
            pendingContentTintColor = newValue
        }
    }

    /// Crea un botón vacío en el rectángulo dado (`AppKit.NSButton.init(frame:)`).
    public override init(frame: NSRect) {
        self.pendingTitle = ""
        super.init(frame: frame)
    }
}
#endif
