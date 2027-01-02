#if !canImport(AppKit)
import Foundation

/// How the lines of a text line up (`AppKit.NSTextAlignment`), with the raw values AppKit gives them on macOS.
public enum NSTextAlignment: Int, Sendable {
    /// Lines start at the left edge.
    case left = 0
    /// Lines are centered.
    case center = 1
    /// Lines end at the right edge.
    case right = 2
    /// Lines fill the width, but the last.
    case justified = 3
    /// Lines start where the script of the text starts them: at the left for left-to-right scripts.
    case natural = 4
}

/// Un texto que se dibuja y edita como una sola pieza (`AppKit.NSText`).
///
/// - Note: Pending in AtomicKit: guarda sus propiedades; no dibuja ni edita el texto
///   todavía.
open class NSText: NSView {
    /// El texto que la vista muestra (`AppKit.NSText.string`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; no se dibuja todavía.
    open var string: String {
        get { AtomicKitPending.note("NSText.string"); return pendingString }
        set {
            AtomicKitPending.note("NSText.string")
            pendingString = newValue
        }
    }

    /// La fuente con la que se dibuja el texto (`AppKit.NSText.font`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; no se dibuja todavía.
    open var font: NSFont? {
        get { AtomicKitPending.note("NSText.font"); return pendingFont }
        set {
            AtomicKitPending.note("NSText.font")
            pendingFont = newValue
        }
    }

    /// La alineación de las líneas del texto (`AppKit.NSText.alignment`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; no se dibuja todavía.
    open var alignment: NSTextAlignment {
        get { AtomicKitPending.note("NSText.alignment"); return pendingAlignment }
        set {
            AtomicKitPending.note("NSText.alignment")
            pendingAlignment = newValue
        }
    }

    private var pendingIsEditable: Bool = false

    /// Whether the user can edit the text.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var isEditable: Bool {
        get {
            AtomicKitPending.note("NSText.isEditable")
            return pendingIsEditable
        }
        set {
            AtomicKitPending.note("NSText.isEditable")
            pendingIsEditable = newValue
        }
    }

    private var pendingString = ""
    private var pendingFont: NSFont?
    private var pendingAlignment: NSTextAlignment = .natural

    /// Crea el texto en el rectángulo dado (`AppKit.NSText.init(frame:)`).
    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSText.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}
#endif
