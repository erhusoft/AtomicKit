// SPDX-License-Identifier: Apache-2.0
import WinSDK
import CAtomicKitWin
import AtomicKitPortable

/// Presents an `NSAlert` with the task dialog of the system, which carries the heading, the detail, the buttons with
/// the titles it was given, and the box that asks whether to show it again. When the system cannot give it, it falls
/// back to a message box, which shows the buttons of the system in place of the titles it was given.
@MainActor
final class Win32AlertPresenter: NSAlertPresenter {
    /// Presents the dialog modally and returns the user's chosen response.
    func runModal(_ alert: NSAlert) -> NSApplication.ModalResponse {
        let buttons = alert.buttons
        if !buttons.isEmpty {
            var verified: Int32 = 0
            let verificationText = alert.showsSuppressionButton ? alert.suppressionButton?.title : nil
            let wideTitles = buttons.map { Array($0.title.utf16) + [0] }
            let ids = (0..<buttons.count).map { Int32(1000 + $0) }
            // El título de cada botón y su respuesta se pasan en paralelo.
            let answer = alert.messageText.withCString(encodedAs: UTF16.self) { heading in
                alert.informativeText.withCString(encodedAs: UTF16.self) { detail in
                    @MainActor func present(_ box: UnsafePointer<UInt16>?) -> Int32 {
                        wideTitles.withUnsafeBufferPointer { titles in
                            ids.withUnsafeBufferPointer { answers in
                                atkwin_task_dialog(NSApplication.shared.keyWindow?.hwnd, heading, detail, box,
                                                   Int32(alert.alertStyle.rawValue),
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
                alert.suppressionButton?.state = verified != 0 ? .on : .off
                return NSApplication.ModalResponse(rawValue: Int(answer))
            }
        }
        return runMessageBox(alert)
    }

    /// Presents a message box of the system, which carries the severity but shows the buttons it has by default.
    private func runMessageBox(_ alert: NSAlert) -> NSApplication.ModalResponse {
        let owner = NSApplication.shared.keyWindow?.hwnd
        let caption = alert.messageText.isEmpty ? "Alert" : alert.messageText
        let body = alert.informativeText.isEmpty ? alert.messageText : alert.informativeText
        var flags: UINT = switch alert.alertStyle {
        case .warning: UINT(MB_ICONWARNING)
        case .informational: UINT(MB_ICONINFORMATION)
        case .critical: UINT(MB_ICONERROR)
        }
        switch alert.buttons.count {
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
            return alert.buttons.count == 2 ? .alertSecondButtonReturn
                : alert.buttons.count >= 3 ? .alertThirdButtonReturn
                : .cancel
        default: return .cancel
        }
    }
}
