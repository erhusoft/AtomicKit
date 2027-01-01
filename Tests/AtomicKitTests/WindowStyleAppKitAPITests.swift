#if !canImport(AppKit)
import Testing
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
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

    @Test func theEffectiveAppearanceIsTheWindowsOwnOrElseTheApplications() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300), styleMask: [.titled])
        window.backend = HeadlessWindowBackend()
        defer { window.close() }
        #expect(window.effectiveAppearance == NSApplication.shared.effectiveAppearance)
        window.appearance = NSAppearance(named: .darkAqua)
        #expect(window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua && window.isDark)
        window.appearance = NSAppearance(named: .aqua)
        #expect(window.effectiveAppearance.name == .aqua && !window.isDark)
    }

    @Test func aChildWindowKnowsItsParent() {
        let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300), styleMask: [.titled])
        parent.backend = HeadlessWindowBackend()
        let child = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 100, height: 40), styleMask: [.borderless, .nonactivatingPanel])
        child.backend = HeadlessWindowBackend()
        defer { child.close(); parent.close() }
        parent.addChildWindow(child, ordered: .above)
        #expect(child.parent === parent && parent.childWindows?.count == 1)
        parent.removeChildWindow(child)
        #expect(child.parent == nil && parent.childWindows == nil)
    }

    #if os(Windows)
    @Test(.enabled(if: Desktop.isPresent)) func aPanelOverItsParentAndTheFrameOnTheScreen() throws {
        let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
                              styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        parent.isReleasedWhenClosed = false
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 100, height: 40),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isReleasedWhenClosed = false
        defer { panel.close(); parent.close() }
        let parentHwnd = try #require(parent.hwnd)
        parent.setFrame(NSRect(x: 150, y: 120, width: 400, height: 300), display: false)
        #expect(parent.frame.origin == NSPoint(x: 150, y: 120), "the frame is where the window is on the screen")
        #expect(parent.convertPoint(toScreen: NSPoint(x: 10, y: 10)) == NSPoint(x: 160, y: 130))
        let screen = try #require(parent.screen)
        #expect(screen.visibleFrame.width > 0 && screen.frame.contains(screen.visibleFrame.origin))
        #expect(panel.isNonActivatingPanel)
        parent.addChildWindow(panel, ordered: .above)
        let hwnd = try #require(panel.hwnd, "showing it makes its window")
        #expect(panel.isVisible && GetWindow(hwnd, UINT(GW_OWNER)) == parentHwnd)
        #expect(DWORD(GetWindowLongPtrW(hwnd, GWL_EXSTYLE)) & DWORD(WS_EX_NOACTIVATE) != 0)
        parent.removeChildWindow(panel)
        #expect(panel.parent == nil && GetWindow(hwnd, UINT(GW_OWNER)) == nil)
    }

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
