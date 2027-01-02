#if !canImport(AppKit)
import Foundation

/// El objeto que los campos de texto avisan de su edición
/// (`AppKit.NSSearchFieldDelegate`, que hereda de `NSTextFieldDelegate`).
///
/// - Note: Pending in AtomicKit: el protocolo existe para que el código compile; los
///   avisos de edición no se entregan todavía.
public protocol NSSearchFieldDelegate: NSTextFieldDelegate {}

/// Un campo de texto de una línea (`AppKit.NSTextField`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda sus propiedades; no dibuja ni
///   edita texto todavía.
open class NSTextField: NSControl {
    /// El texto tenue que el campo muestra cuando está vacío
    /// (`AppKit.NSTextField.placeholderString`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; el campo no dibuja su
    ///   texto todavía.
    open var placeholderString: String? {
        get { AtomicKitPending.note("NSTextField.placeholderString"); return pendingPlaceholderString }
        set {
            AtomicKitPending.note("NSTextField.placeholderString")
            pendingPlaceholderString = newValue
        }
    }

    weak var pendingDelegate: (any NSTextFieldDelegate)?

    /// The recipient of text field editing notifications.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var delegate: (any NSTextFieldDelegate)? {
        get {
            AtomicKitPending.note("NSTextField.delegate")
            return pendingDelegate
        }
        set {
            AtomicKitPending.note("NSTextField.delegate")
            pendingDelegate = newValue
        }
    }

    private var pendingBackgroundColor: NSColor?

    /// The color behind the field text.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var backgroundColor: NSColor? {
        get {
            AtomicKitPending.note("NSTextField.backgroundColor")
            return pendingBackgroundColor
        }
        set {
            AtomicKitPending.note("NSTextField.backgroundColor")
            pendingBackgroundColor = newValue
        }
    }

    /// Creates a label with the given text.
    ///
    /// - Note: Pending in AtomicKit: Stores the supplied text.
    public convenience init(labelWithString stringValue: String) {
        AtomicKitPending.note("NSTextField.init(labelWithString:)")
        self.init(frame: .zero)
        self.stringValue = stringValue
    }

    /// Receives a notification when editing begins.
    ///
    /// - Note: Pending in AtomicKit: Requires delivery of text field editing events.
    open func textDidBeginEditing(_ notification: Notification) {
        AtomicKitPending.note("NSTextField.textDidBeginEditing(_:)")
    }

    /// Receives a notification when the text changes.
    ///
    /// - Note: Pending in AtomicKit: Requires delivery of text field editing events.
    open func textDidChange(_ notification: Notification) {
        AtomicKitPending.note("NSTextField.textDidChange(_:)")
    }

    /// Receives a notification when editing ends.
    ///
    /// - Note: Pending in AtomicKit: Requires delivery of text field editing events.
    open func textDidEndEditing(_ notification: Notification) {
        AtomicKitPending.note("NSTextField.textDidEndEditing(_:)")
    }

    private var pendingPlaceholderString: String?

    /// Crea el campo en el rectángulo dado (`AppKit.NSTextField.init(frame:)`).
    public override init(frame: NSRect) {
        super.init(frame: frame)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSTextField.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}

/// Un campo de texto de búsqueda, con la lupa y el botón de limpiar
/// (`AppKit.NSSearchField`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda su delegado; no dibuja ni
///   edita todavía.
open class NSSearchField: NSTextField {
    /// El objeto que avisa de la búsqueda y su edición (`AppKit.NSSearchField.delegate`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; los avisos no se entregan
    ///   todavía.
    @_nonoverride
    open var delegate: (any NSSearchFieldDelegate)? {
        get { AtomicKitPending.note("NSSearchField.delegate"); return pendingDelegate as? any NSSearchFieldDelegate }
        set {
            AtomicKitPending.note("NSSearchField.delegate")
            pendingDelegate = newValue
        }
    }

    /// Crea el campo de búsqueda en el rectángulo dado
    /// (`AppKit.NSSearchField.init(frame:)`).
    public override init(frame: NSRect) {
        super.init(frame: frame)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSSearchField.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}
#endif
