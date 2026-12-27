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

    private var pendingLineBreakMode: NSLineBreakMode = .byWordWrapping

    /// The rule used to wrap or truncate the control text.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var lineBreakMode: NSLineBreakMode {
        get {
            AtomicKitPending.note("NSControl.lineBreakMode")
            return pendingLineBreakMode
        }
        set {
            AtomicKitPending.note("NSControl.lineBreakMode")
            pendingLineBreakMode = newValue
        }
    }

    private weak var pendingTarget: AnyObject?

    /// The object that receives the action.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value. Invoking the action requires a Swift action dispatch mechanism.
    open var target: AnyObject? {
        get {
            AtomicKitPending.note("NSControl.target")
            return pendingTarget
        }
        set {
            AtomicKitPending.note("NSControl.target")
            pendingTarget = newValue
        }
    }

    private var pendingAction: Selector?

    /// The selector sent when the control is activated.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value. Invoking the action requires a Swift action dispatch mechanism.
    open var action: Selector? {
        get {
            AtomicKitPending.note("NSControl.action")
            return pendingAction
        }
        set {
            AtomicKitPending.note("NSControl.action")
            pendingAction = newValue
        }
    }

    private var pendingStringValue = ""

    /// Crea el control en el rectángulo dado (`AppKit.NSControl.init(frame:)`).
    public override init(frame: NSRect) {
        super.init(frame: frame)
    }
}
#endif
