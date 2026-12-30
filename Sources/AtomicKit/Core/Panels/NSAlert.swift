import Foundation
#if canImport(AppKit)
import AppKit

/// A dialog that presents a message and lets the user choose a response
/// (`AppKit.NSAlert`): on macOS the alert of the system is the one of AppKit.
public typealias NSAlert = AppKit.NSAlert
#else
/// A dialog that presents a message and lets the user choose a response (`AppKit.NSAlert`).
///
/// The alert holds what it says and the buttons it offers; the backend of the system presents it. On Windows,
/// AtomicKitWin32 presents it with the task dialog of the system once `AtomicKitBackend.install()` has run.
@MainActor
open class NSAlert: NSObject {
    /// The severity of the message.
    public enum Style: UInt, Sendable {
        case warning = 0
        case informational = 1
        case critical = 2
    }

    /// The heading of the alert.
    open var messageText: String = ""

    /// Additional detail below the heading.
    open var informativeText: String = ""

    /// The severity used to present the alert.
    open var alertStyle: NSAlert.Style = .warning

    private var storedButtons: [NSButton] = []

    /// The buttons added to the alert, in insertion order.
    open var buttons: [NSButton] { storedButtons }

    private var pendingShowsSuppressionButton = false

    /// Whether the alert carries the box that asks whether to show it again
    /// (`AppKit.NSAlert.showsSuppressionButton`).
    ///
    /// Making it true makes `suppressionButton` if there was none.
    open var showsSuppressionButton: Bool {
        get { pendingShowsSuppressionButton }
        set {
            pendingShowsSuppressionButton = newValue
            if newValue, suppressionButton == nil { suppressionButton = NSButton(frame: .zero) }
        }
    }

    /// The box that asks whether to show the alert again
    /// (`AppKit.NSAlert.suppressionButton`), when `showsSuppressionButton` made it.
    ///
    /// Its title is what the box shows, and after `runModal()` its state is what the user chose.
    open private(set) var suppressionButton: NSButton?

    /// Creates an empty alert.
    public override init() {
        super.init()
    }

    /// Creates an alert for an error.
    public convenience init(error: any Error) {
        self.init()
        messageText = error.localizedDescription
    }

    /// Adds a response button with the given title.
    @discardableResult
    open func addButton(withTitle title: String) -> NSButton {
        let button = NSButton(frame: .zero)
        button.title = title
        storedButtons.append(button)
        return button
    }

    /// Presents the dialog modally and returns the user's chosen response.
    ///
    /// The backend that was installed presents it; with none, it answers as if it was cancelled.
    @discardableResult
    open func runModal() -> NSApplication.ModalResponse {
        guard let presenter = NSAlert.presenter else {
            AtomicKitPending.note("NSAlert.runModal without a backend")
            return .cancel
        }
        return presenter.runModal(self)
    }
}

/// What presents an alert on a system: the backend installs one, and `runModal()` hands the alert to it. It answers
/// with the response of the button the user chose, and leaves the state of `suppressionButton` as the user left it.
@MainActor
package protocol NSAlertPresenter: AnyObject {
    func runModal(_ alert: NSAlert) -> NSApplication.ModalResponse
}

extension NSAlert {
    /// The presenter that the backend of the system installed.
    package static var presenter: (any NSAlertPresenter)?
}
#endif
