#if !canImport(AppKit)
import Foundation

/// A push button that sends its action when activated.
open class NSButton: NSControl {
    private var isTrackingClick = false

    /// Whether the button can take focus for keyboard activation.
    open override var acceptsFirstResponder: Bool { isEnabled }

    /// Creates a button that sends a registered named action.
    public convenience init(title: String, target: Any?, action: Selector?) {
        self.init(frame: .zero)
        self.title = title
        self.target = target.map { $0 as AnyObject }
        self.action = action
    }

    /// Creates a button with a local action closure.
    public convenience init(title: String, onAction: @escaping (NSControl) -> Void) {
        self.init(frame: .zero)
        self.title = title
        self.onAction = onAction
    }

    open override func mouseDown(with event: NSEvent) {
        isTrackingClick = isEnabled && bounds.contains(event.locationInWindow)
    }

    open override func mouseUp(with event: NSEvent) {
        let activates = isTrackingClick && bounds.contains(event.locationInWindow)
        isTrackingClick = false
        if activates { performClick(nil) }
    }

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

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSButton.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}
#endif
