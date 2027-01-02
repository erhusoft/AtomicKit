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

    /// The text the control shows or edits (`AppKit.NSControl.stringValue`). Setting it drops the attributes an
    /// attributed value brought: the text takes those of the control.
    open var stringValue: String {
        get { storedAttributedString?.string ?? storedString }
        set {
            storedString = newValue
            storedAttributedString = nil
            textDidChangeForDisplay()
        }
    }

    /// The text as the app gave it in `stringValue`.
    private var storedString = ""
    /// The text with attributes, when the app gave it in `attributedStringValue`.
    private var storedAttributedString: NSAttributedString?
    /// Whether the text came with its own attributes.
    package var hasAttributedStringValue: Bool { storedAttributedString != nil }

    /// The rule used to wrap or truncate the text (`AppKit.NSControl.lineBreakMode`).
    open var lineBreakMode: NSLineBreakMode = .byWordWrapping {
        didSet { if lineBreakMode != oldValue { textDidChangeForDisplay() } }
    }

    /// How the lines of the text line up (`AppKit.NSControl.alignment`).
    open var alignment: NSTextAlignment = .natural {
        didSet { if alignment != oldValue { textDidChangeForDisplay() } }
    }

    /// How what the control shows stands out from what is behind it, as AppKit keeps it in the control's cell: a
    /// table cell view passes on the style of its row.
    package var cellBackgroundStyle: NSView.BackgroundStyle = .normal {
        didSet { if cellBackgroundStyle != oldValue { needsDisplay = true } }
    }

    /// The text, its size or its look changed: the control measures and draws again.
    package func textDidChangeForDisplay() {
        invalidateIntrinsicContentSize()
        needsDisplay = true
    }

    /// The attributes that text given in `stringValue` takes: the font, and the alignment and line break mode.
    package var defaultTextAttributes: [NSAttributedString.Key: Any] {
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        style.lineBreakMode = lineBreakMode
        var attributes: [NSAttributedString.Key: Any] = [.paragraphStyle: style]
        if let font { attributes[.font] = font }
        return attributes
    }

    /// The size that holds the content within the given size (`AppKit.NSControl.sizeThatFits(_:)`).
    open func sizeThatFits(_ size: NSSize) -> NSSize {
        let intrinsic = intrinsicContentSize
        return NSSize(width: intrinsic.width < 0 ? size.width : min(intrinsic.width, size.width),
                      height: intrinsic.height < 0 ? size.height : intrinsic.height)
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

    /// The font of the text (`AppKit.NSControl.font`).
    open var font: NSFont? {
        didSet { if font !== oldValue { textDidChangeForDisplay() } }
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

    /// The text with its attributes (`AppKit.NSControl.attributedStringValue`): the one the app gave, or the plain
    /// text with the attributes of the control.
    open var attributedStringValue: NSAttributedString {
        get { storedAttributedString ?? NSAttributedString(string: storedString, attributes: defaultTextAttributes) }
        set {
            storedAttributedString = newValue.copy() as? NSAttributedString ?? newValue
            storedString = newValue.string
            textDidChangeForDisplay()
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
