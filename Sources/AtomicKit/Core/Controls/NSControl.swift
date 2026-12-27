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

    /// The size category of a control.
    public enum ControlSize: UInt, Sendable {
        /// The standard control size.
        case regular = 0
        /// A compact control size.
        case small = 1
        /// The smallest control size.
        case mini = 2
        /// A large control size.
        case large = 3
        /// The largest control size.
        case extraLarge = 4
    }

    private var pendingCell: NSCell?

    /// The cell associated with the control.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var cell: NSCell? {
        get {
            AtomicKitPending.note("NSControl.cell")
            return pendingCell
        }
        set {
            AtomicKitPending.note("NSControl.cell")
            pendingCell = newValue
        }
    }

    private var pendingFont: NSFont?

    /// The font associated with the control text.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var font: NSFont? {
        get {
            AtomicKitPending.note("NSControl.font")
            return pendingFont
        }
        set {
            AtomicKitPending.note("NSControl.font")
            pendingFont = newValue
        }
    }

    private var pendingControlSize: NSControl.ControlSize = .regular

    /// The size category requested for the control.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var controlSize: NSControl.ControlSize {
        get {
            AtomicKitPending.note("NSControl.controlSize")
            return pendingControlSize
        }
        set {
            AtomicKitPending.note("NSControl.controlSize")
            pendingControlSize = newValue
        }
    }

    private var pendingAttributedStringValue: NSAttributedString = NSAttributedString(string: "")

    /// The attributed text displayed by the control.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var attributedStringValue: NSAttributedString {
        get {
            AtomicKitPending.note("NSControl.attributedStringValue")
            return pendingAttributedStringValue
        }
        set {
            AtomicKitPending.note("NSControl.attributedStringValue")
            pendingAttributedStringValue = newValue
        }
    }

    /// Simulates activation of the control.
    ///
    /// - Note: Pending in AtomicKit: Invoking an action requires a Swift action dispatch mechanism.
    open func performClick(_ sender: Any?) {
        AtomicKitPending.note("NSControl.performClick(_:)")
    }

    private var pendingStringValue = ""

    /// Crea el control en el rectángulo dado (`AppKit.NSControl.init(frame:)`).
    public override init(frame: NSRect) {
        super.init(frame: frame)
    }
}
#endif
