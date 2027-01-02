#if !canImport(AppKit)
import Foundation

/// La base de los controles de la interfaz: piezas que muestran valores de la app
/// (`AppKit.NSControl`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda su valor de texto; no dibuja
///   ni responde a teclado todavía.
open class NSControl: NSView {
    /// El estado de un control con casilla: marcada, sin marcar o a medias
    /// (`AppKit.NSControl.StateValue`).
    public struct StateValue: RawRepresentable, Hashable, Sendable {
        public let rawValue: Int

        public init(rawValue: Int) { self.rawValue = rawValue }

        /// La casilla está marcada (`AppKit.NSControl.StateValue.on`).
        public static let on = StateValue(rawValue: 1)
        /// La casilla no está marcada (`AppKit.NSControl.StateValue.off`).
        public static let off = StateValue(rawValue: 0)
        /// La casilla está a medias (`AppKit.NSControl.StateValue.mixed`).
        public static let mixed = StateValue(rawValue: -1)
    }

    private var pendingState = NSControl.StateValue.off

    /// El estado del control, como el de una casilla (`AppKit.NSControl.state`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; el control no dibuja su
    ///   casilla todavía.
    open var state: NSControl.StateValue {
        get {
            AtomicKitPending.note("NSControl.state")
            return pendingState
        }
        set {
            AtomicKitPending.note("NSControl.state")
            pendingState = newValue
        }
    }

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

    /// The receiver of the control's named action. A nil receiver uses the responder chain.
    open weak var target: AnyObject?

    /// The action sent when the control is activated.
    open var action: Selector?

    /// The closure invoked when the control is activated.
    ///
    /// Prefer this for actions that belong to the control. The closure receives the
    /// control as its sender on the main actor and takes precedence over ``action``.
    ///
    /// ```swift
    /// button.onAction = { [weak editor] _ in editor?.save() }
    /// ```
    public final var onAction: ((NSControl) -> Void)?

    /// Whether the control accepts activation.
    open var isEnabled = true

    /// Sends a named action with this control as the sender.
    @discardableResult
    open func sendAction(_ action: Selector?, to target: Any?) -> Bool {
        guard let action else { return false }
        return NSApp.sendAction(action, to: target, from: self)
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

    /// Activates the control and delivers its configured action.
    open func performClick(_ sender: Any?) {
        guard isEnabled else { return }
        if let onAction {
            onAction(self)
        } else {
            sendAction(action, to: target)
        }
    }

    private var pendingStringValue = ""

    /// Crea el control en el rectángulo dado (`AppKit.NSControl.init(frame:)`).
    public override init(frame: NSRect) {
        super.init(frame: frame)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSControl.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}
#endif
