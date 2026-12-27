#if !canImport(AppKit)
import Foundation

/// Un campo de texto grande, con scroll y edición completa
/// (`AppKit.NSTextView`).
///
/// - Note: Pending in AtomicKit: el tipo existe con su inicializador; no dibuja ni
///   edita todavía.
open class NSTextView: NSText {
    /// Crea la vista de texto en el rectángulo dado (`AppKit.NSTextView.init(frame:)`).
    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }
}
#endif
