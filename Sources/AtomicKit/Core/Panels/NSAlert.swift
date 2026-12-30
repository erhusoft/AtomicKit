#if !canImport(AppKit)
import Foundation
#if canImport(WinSDK)
import WinSDK
#endif

/// A dialog that presents a message and lets the user choose a response (`AppKit.NSAlert`).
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
    @discardableResult
    open func runModal() -> NSApplication.ModalResponse {
        #if canImport(WinSDK)
        let owner = NSApplication.shared.keyWindow?.hwnd
        let caption = messageText.isEmpty ? "Alert" : messageText
        let body = informativeText.isEmpty ? messageText : informativeText
        var flags: UINT = switch alertStyle {
        case .warning: UINT(MB_ICONWARNING)
        case .informational: UINT(MB_ICONINFORMATION)
        case .critical: UINT(MB_ICONERROR)
        }
        switch storedButtons.count {
        case 0, 1: flags |= UINT(MB_OK)
        case 2: flags |= UINT(MB_OKCANCEL)
        default: flags |= UINT(MB_YESNOCANCEL)
        }
        let result: Int32 = body.withCString(encodedAs: UTF16.self) { bodyPtr in
            caption.withCString(encodedAs: UTF16.self) { captionPtr in
                MessageBoxW(owner, bodyPtr, captionPtr, flags)
            }
        }
        switch result {
        case IDOK, IDYES: return .alertFirstButtonReturn
        case IDNO: return .alertSecondButtonReturn
        case IDCANCEL:
            return storedButtons.count == 2 ? .alertSecondButtonReturn
                : storedButtons.count >= 3 ? .alertThirdButtonReturn
                : .cancel
        default: return .cancel
        }
        #else
        return .cancel
        #endif
    }
}

extension NSApplication.ModalResponse {
    /// The response associated with the first button added to an alert.
    public static let alertFirstButtonReturn = Self(rawValue: 1000)
    /// The response associated with the second button added to an alert.
    public static let alertSecondButtonReturn = Self(rawValue: 1001)
    /// The response associated with the third button added to an alert.
    public static let alertThirdButtonReturn = Self(rawValue: 1002)
}
#endif
