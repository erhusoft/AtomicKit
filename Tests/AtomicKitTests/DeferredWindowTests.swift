#if !canImport(AppKit)
import Testing
import WinSDK
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif

/// A window that is asked for deferred, as on the Mac, gets no window of the system until the one who asks makes it:
/// a panel that does not activate has to be one before there is a window, or it would have the one of a plain
/// window, which takes the foreground from the window it hangs from.
@MainActor @Suite(.serialized) struct DeferredWindowTests {
    /// The windows of these tests are the ones of Windows, which come from its backend.

    @Test func aDeferredWindowHasNoWindowOfTheSystemUntilItIsMade() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 120, height: 40),
                              styleMask: [.borderless], backing: .buffered, defer: true)
        defer { window.close() }
        #expect(window.hwnd == nil, "nothing is made while it is deferred")
    }

    /// As on the Mac, showing a window that was asked for deferred makes its window of the system then.
    @Test func aDeferredWindowThatIsShownHasItsWindowAndIsVisible() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 120, height: 40),
                              styleMask: [.titled], backing: .buffered, defer: true)
        defer { window.close() }
        window.makeKeyAndOrderFront(nil)
        #expect(window.hwnd != nil, "showing it makes its window of the system")
        #expect(window.isVisible)
        window.orderOut(nil)
        #expect(!window.isVisible)
    }

    @Test func aNonActivatingPanelIsOneWindowThatNeverActivates() throws {
        let window = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 120, height: 40),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        defer { window.close() }
        let hwnd = try #require(window.hwnd, "the panel has its window")
        // It is a popup of the system that never takes the foreground, out of the taskbar, and with no caption:
        // the one of a plain window, with a title bar, would take it.
        let exStyle = DWORD(GetWindowLongPtrW(hwnd, GWL_EXSTYLE))
        #expect(exStyle & DWORD(WS_EX_NOACTIVATE) != 0)
        #expect(exStyle & DWORD(WS_EX_TOOLWINDOW) != 0)
        #expect(exStyle & DWORD(WS_EX_APPWINDOW) == 0)
        let style = DWORD(GetWindowLongPtrW(hwnd, GWL_STYLE))
        #expect(style & DWORD(WS_POPUP) != 0)
        #expect(style & DWORD(WS_CAPTION) == 0)
        #expect(window.isNonActivatingPanel)
    }
}
#endif
