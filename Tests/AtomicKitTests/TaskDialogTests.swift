#if !canImport(AppKit)
import Testing
import WinSDK
@testable import AtomicKitPortable
import AtomicKit

/// Clicks in the task dialog from outside its modal loop. The dialog answers the task-dialog messages: the one of
/// the box of whether to show it again, and the one of the button with the answer. What its children show is kept
/// for the report.
final class DialogClicker: @unchecked Sendable {
    nonisolated(unsafe) static var foundDialog = false
    nonisolated(unsafe) static var clickedBoxByChild = false
    nonisolated(unsafe) static var clickedButtonByChild = false
    nonisolated(unsafe) static var dialog: HWND?
    nonisolated(unsafe) static var wantedPID: DWORD = 0
    /// What the dialog holds, as its children tell it: class and text of each one.
    nonisolated(unsafe) static var children = ""

    private static let clickVerification = UINT(0x0400 + 113) /* TDM_CLICK_VERIFICATION, CommCtrl.h */
    private static let clickButton = UINT(0x0400 + 102) /* TDM_CLICK_BUTTON, CommCtrl.h */

    static func visibleDialog() -> HWND? {
        DialogClicker.dialog = nil
        DialogClicker.wantedPID = GetCurrentProcessId()
        EnumWindows({ h, _ in
            var owner: DWORD = 0
            GetWindowThreadProcessId(h, &owner)
            if owner != DialogClicker.wantedPID || !IsWindowVisible(h) { return true }
            var name = [WCHAR](repeating: 0, count: 64)
            GetClassNameW(h, &name, 64)
            if String(decoding: name.prefix(while: { $0 != 0 }), as: UTF16.self) == "#32770" {
                DialogClicker.dialog = h
                return false
            }
            return true
        }, LPARAM(0))
        return DialogClicker.dialog
    }

    static func recordChildren(of parent: HWND) {
        EnumChildWindows(parent, { h, _ in
            var name = [WCHAR](repeating: 0, count: 64)
            GetClassNameW(h, &name, 64)
            let klass = String(decoding: name.prefix(while: { $0 != 0 }), as: UTF16.self)
            var text = [WCHAR](repeating: 0, count: 256)
            let length = GetWindowTextW(h, &text, 256)
            let title = String(decoding: text.prefix(Int(length)), as: UTF16.self)
            DialogClicker.children += "[\(klass) '\(title)'] "
            return true
        }, LPARAM(0))
    }

    /// Waits for the dialog, marks the box, and answers with the second button.
    func click() {
        var handle: HWND?
        for _ in 0..<200 where handle == nil {
            handle = Self.visibleDialog()
            if handle == nil { Sleep(50) }
        }
        guard let dialog = handle else { return }
        Self.foundDialog = true
        Sleep(300)
        Self.recordChildren(of: dialog)
        // The box of whether to show it again, and then the answer.
        _ = SendMessageW(dialog, Self.clickVerification, WPARAM(1), LPARAM(1))
        Sleep(150)
        _ = SendMessageW(dialog, Self.clickButton, WPARAM(1001), LPARAM(0))
    }
}

/// The task dialog of the system, over the activation context that shell32 carries: it comes up with the heading,
/// the detail, the titles it was given, and the box it was asked for, and it answers with the button the clicker
/// pressed and the state the box took.
@MainActor @Suite(.serialized, .enabled(if: Desktop.isPresent)) struct TaskDialogTests {
    @Test func theDialogComesUpAndTakesTheBoxAndTheAnswer() async throws {
        AtomicKitBackend.install()
        let clicker = DialogClicker()
        let clicking = Task.detached { clicker.click() }
        let alert = NSAlert()
        alert.messageText = "Save your work?"
        alert.informativeText = "If you don't save, your changes will be lost."
        alert.alertStyle = .warning
        alert.showsSuppressionButton = true
        alert.suppressionButton?.title = "Don't ask again"
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Don't save")
        let answer = alert.runModal()
        _ = await clicking.result
        print("hijos: \(DialogClicker.children)")
        #expect(DialogClicker.foundDialog, "the dialog of the alert came up")
        #expect(answer.rawValue == NSApplication.ModalResponse.alertSecondButtonReturn.rawValue,
                "the answer is the button the clicker pressed")
        #expect(alert.suppressionButton?.state == .on, "the box of whether to show it again took the click")
    }
}
#endif
