import Foundation
#if canImport(AppKit)
import AppKit

/// A dialog that presents a message and lets the user choose a response
/// (`AppKit.NSAlert`): on macOS the alert of the system is the one of AppKit.
public typealias NSAlert = AppKit.NSAlert
#elseif canImport(WinSDK)
import WinSDK
import CAtomicKitWin

/// A dialog that presents a message and lets the user choose a response (`AppKit.NSAlert`).
///
/// On Windows it presents the task dialog of the system, which carries the heading, the detail, the buttons with the
/// titles it was given, and the box that asks whether to show it again. When the system cannot give it, it falls back
/// to a message box, which shows the buttons of the system in place of the titles it was given.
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
    @discardableResult
    open func runModal() -> NSApplication.ModalResponse {
        let buttons = storedButtons
        if !buttons.isEmpty {
            var verified: Int32 = 0
            let verificationText = pendingShowsSuppressionButton ? suppressionButton?.title : nil
            let wideTitles = buttons.map { Array($0.title.utf16) + [0] }
            let ids = (0..<buttons.count).map { Int32(1000 + $0) }
            // El título de cada botón y su respuesta se pasan en paralelo.
            let answer = messageText.withCString(encodedAs: UTF16.self) { heading in
                informativeText.withCString(encodedAs: UTF16.self) { detail in
                    @MainActor func present(_ box: UnsafePointer<UInt16>?) -> Int32 {
                        wideTitles.withUnsafeBufferPointer { titles in
                            ids.withUnsafeBufferPointer { answers in
                                atkwin_task_dialog(NSApplication.shared.keyWindow?.hwnd, heading, detail, box,
                                                   Int32(alertStyle.rawValue),
                                                   UnsafeRawPointer(titles.baseAddress!).assumingMemoryBound(to: UnsafePointer<UInt16>?.self),
                                                   UnsafeRawPointer(answers.baseAddress!).assumingMemoryBound(to: Int32.self),
                                                   Int32(buttons.count), &verified)
                            }
                        }
                    }
                    if let verificationText {
                        return verificationText.withCString(encodedAs: UTF16.self) { box in present(box) }
                    }
                    return present(nil)
                }
            }
            if answer >= 0 {
                suppressionButton?.state = verified != 0 ? .on : .off
                return NSApplication.ModalResponse(rawValue: Int(answer))
            }
        }
        return runMessageBox()
    }

    /// Presents a message box of the system, which carries the severity but shows the buttons it has by default.
    private func runMessageBox() -> NSApplication.ModalResponse {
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
    }
}
#endif
