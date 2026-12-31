#if !canImport(AppKit)
import Testing
@testable import AtomicKitPortable
import AtomicKit
#if os(Windows)
import WinSDK
#endif

/// What a window shows of its title bar and its buttons comes from the API of AppKit: the style mask, the transparent
/// title bar and the collection behavior.
@MainActor @Suite(.serialized) struct WindowStyleAppKitAPITests {
    @Test func theContentGoesUnderATransparentTitleBarOfAFullSizeContentView() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
                              styleMask: [.titled, .closable, .resizable, .miniaturizable])
        window.backend = HeadlessWindowBackend()
        defer { window.close() }
        #expect(!window.isTitlebarOverContent)
        window.styleMask.insert(.fullSizeContentView)
        #expect(!window.isTitlebarOverContent, "an opaque title bar still covers the content")
        window.titlebarAppearsTransparent = true
        #expect(window.isTitlebarOverContent)
        window.styleMask.remove(.fullSizeContentView)
        #expect(!window.isTitlebarOverContent)
    }

    @Test func aWindowWithoutAWindowOfTheSystemHasNoNumber() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300), styleMask: [.titled])
        window.backend = HeadlessWindowBackend()
        defer { window.close() }
        #expect(window.windowNumber == 0)
        window.collectionBehavior.insert(.fullScreenNone)
        #expect(window.collectionBehavior == [.fullScreenNone])
    }

    #if os(Windows)
    @Test(.enabled(if: Desktop.isPresent)) func theButtonsOfTheWindowFollowItsStyleAndItsCollectionBehavior() throws {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
                              styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let hwnd = try #require(window.hwnd)
        #expect(window.windowNumber > 0)
        func style() -> LONG_PTR { GetWindowLongPtrW(hwnd, GWL_STYLE) }
        #expect(style() & LONG_PTR(WS_MAXIMIZEBOX) != 0 && style() & LONG_PTR(WS_MINIMIZEBOX) != 0)
        window.collectionBehavior.insert(.fullScreenNone)
        #expect(style() & LONG_PTR(WS_MAXIMIZEBOX) == 0)
        window.collectionBehavior.remove(.fullScreenNone)
        #expect(style() & LONG_PTR(WS_MAXIMIZEBOX) != 0)
        window.styleMask.remove(.miniaturizable)
        #expect(style() & LONG_PTR(WS_MINIMIZEBOX) == 0)
        window.styleMask.remove(.resizable)
        #expect(style() & LONG_PTR(WS_THICKFRAME) == 0 && style() & LONG_PTR(WS_MAXIMIZEBOX) == 0)
    }
    #endif
}
#endif
