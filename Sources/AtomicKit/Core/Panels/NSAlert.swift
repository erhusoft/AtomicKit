#if !canImport(AppKit)
import Foundation

/// A dialog that presents a message and lets the user choose a response.
///
/// - Note: Pending in AtomicKit: Stores alert configuration and returns a cancellation response.
@MainActor
open class NSAlert: NSObject {
    /// The severity of the message.
    public enum Style: UInt, Sendable {
        /// Indicates an issue that needs attention.
        case warning = 0
        /// Presents general information.
        case informational = 1
        /// Highlights a serious problem.
        case critical = 2
    }

    private var pendingMessageText: String = ""

    /// The heading of the alert.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var messageText: String {
        get {
            AtomicKitPending.note("NSAlert.messageText")
            return pendingMessageText
        }
        set {
            AtomicKitPending.note("NSAlert.messageText")
            pendingMessageText = newValue
        }
    }

    private var pendingInformativeText: String = ""

    /// Additional detail below the heading.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var informativeText: String {
        get {
            AtomicKitPending.note("NSAlert.informativeText")
            return pendingInformativeText
        }
        set {
            AtomicKitPending.note("NSAlert.informativeText")
            pendingInformativeText = newValue
        }
    }

    private var pendingAlertStyle: NSAlert.Style = .warning

    /// The severity used to present the alert.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var alertStyle: NSAlert.Style {
        get {
            AtomicKitPending.note("NSAlert.alertStyle")
            return pendingAlertStyle
        }
        set {
            AtomicKitPending.note("NSAlert.alertStyle")
            pendingAlertStyle = newValue
        }
    }

    private var pendingButtons: [NSButton] = []

    /// The buttons added to the alert, in insertion order.
    ///
    /// - Note: Pending in AtomicKit: Returns the stored buttons.
    open var buttons: [NSButton] {
        AtomicKitPending.note("NSAlert.buttons")
        return pendingButtons
    }

    /// Creates an empty alert.
    ///
    /// - Note: Pending in AtomicKit: Creates an alert configuration.
    public override init() {
        AtomicKitPending.note("NSAlert.init()")
        super.init()
    }

    /// Creates an alert for an error.
    ///
    /// - Note: Pending in AtomicKit: Uses the error description as the heading.
    public convenience init(error: any Error) {
        AtomicKitPending.note("NSAlert.init(error:)")
        self.init()
        pendingMessageText = error.localizedDescription
    }

    /// Adds a response button with the given title.
    ///
    /// - Note: Pending in AtomicKit: Stores the button. Handling its activation requires a native dialog and an action dispatch mechanism.
    @discardableResult
    open func addButton(withTitle title: String) -> NSButton {
        AtomicKitPending.note("NSAlert.addButton(withTitle:)")
        let button = NSButton(frame: .zero)
        button.title = title
        pendingButtons.append(button)
        return button
    }

    /// Presents the dialog and waits for a response.
    ///
    /// - Note: Pending in AtomicKit: Returns cancellation immediately.
    @discardableResult
    open func runModal() -> NSApplication.ModalResponse {
        AtomicKitPending.note("NSAlert.runModal()")
        return .cancel
    }
}

extension NSApplication.ModalResponse {
    /// The response associated with the first button added to an alert.
    public static let alertFirstButtonReturn = Self(rawValue: 1000)
}
#endif
