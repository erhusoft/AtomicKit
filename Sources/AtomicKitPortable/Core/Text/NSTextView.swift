#if !canImport(AppKit)
import Foundation

/// Un campo de texto grande, con scroll y edición completa
/// (`AppKit.NSTextView`).
///
/// - Note: Pending in AtomicKit: el tipo existe con su inicializador; no dibuja ni
///   edita todavía.
open class NSTextView: NSText {
    private weak var pendingDelegate: (any NSTextViewDelegate)?

    /// The recipient of text editing notifications.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var delegate: (any NSTextViewDelegate)? {
        get {
            AtomicKitPending.note("NSTextView.delegate")
            return pendingDelegate
        }
        set {
            AtomicKitPending.note("NSTextView.delegate")
            pendingDelegate = newValue
        }
    }

    private var pendingBackgroundColor: NSColor = .windowBackgroundColor

    /// The color behind the text.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var backgroundColor: NSColor {
        get {
            AtomicKitPending.note("NSTextView.backgroundColor")
            return pendingBackgroundColor
        }
        set {
            AtomicKitPending.note("NSTextView.backgroundColor")
            pendingBackgroundColor = newValue
        }
    }

    /// Creates a scroll view containing a text view.
    ///
    /// - Note: Pending in AtomicKit: Stores a text view as the document view. Text editing and scrolling are pending.
    open class func scrollableTextView() -> NSScrollView {
        AtomicKitPending.note("NSTextView.scrollableTextView()")
        let scrollView = NSScrollView()
        scrollView.documentView = NSTextView(frame: .zero)
        return scrollView
    }

    /// Handles a command for the text find panel.
    ///
    /// - Note: Pending in AtomicKit: Requires text searching and Swift action dispatch.
    open func performFindPanelAction(_ sender: Any?) {
        AtomicKitPending.note("NSTextView.performFindPanelAction(_:)")
    }

    /// Crea la vista de texto en el rectángulo dado (`AppKit.NSTextView.init(frame:)`).
    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSTextView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}
#endif
