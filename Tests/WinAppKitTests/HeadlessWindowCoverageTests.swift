import Testing
import WinAppKit
import WinCoreGraphics

/// Direct checks of `NSWindow` behaviour that the headless suite did not cover yet: key-window handling, hiding,
/// the maximum size and the content view frame. Each test starts from an empty application window list.
@MainActor
@Suite("HeadlessWindowCoverage", .serialized)
struct HeadlessWindowCoverageTests {
    private func resetApplicationWindows() {
        for window in WinAppKit.NSApplication.shared.windows {
            window.close()
        }
    }

    private func makeWindow(
        styleMask: WinAppKit.NSWindowStyleMask = [.titled, .closable, .resizable, .miniaturizable]
    ) -> (WinAppKit.NSWindow, WinAppKit.HeadlessWindowBackend) {
        let window = WinAppKit.NSWindow(
            contentRect: WinCoreGraphics.CGRect(x: 100, y: 100, width: 480, height: 320),
            styleMask: styleMask
        )
        let backend = WinAppKit.HeadlessWindowBackend()
        window.backend = backend
        return (window, backend)
    }

    @Test
    func makeKeyMovesKeyStatusFromThePreviousWindow() {
        resetApplicationWindows()
        let (first, _) = makeWindow()
        let (second, _) = makeWindow()
        first.makeKeyAndOrderFront(nil)
        second.makeKeyAndOrderFront(nil)

        first.makeKey()
        second.makeKey()

        #expect(second.isKeyWindow)
        #expect(!first.isKeyWindow)
        #expect(WinAppKit.NSApplication.shared.keyWindow === second)
        first.close()
        second.close()
    }

    @Test
    func orderOutHidesTheWindowAndPassesKeyToAnotherVisibleWindow() {
        resetApplicationWindows()
        let (first, _) = makeWindow()
        let (second, _) = makeWindow()
        first.makeKeyAndOrderFront(nil)
        second.makeKeyAndOrderFront(nil)

        second.orderOut(nil)

        #expect(!second.isVisible)
        #expect(!second.isKeyWindow)
        #expect(first.isKeyWindow)
        #expect(WinAppKit.NSApplication.shared.keyWindow === first)
        first.close()
        second.close()
    }

    @Test
    func setContentSizeClampsToMaximumSize() {
        resetApplicationWindows()
        let (window, backend) = makeWindow()
        window.maxSize = WinCoreGraphics.CGSize(width: 400, height: 300)

        window.setContentSize(WinCoreGraphics.CGSize(width: 1000, height: 1000))

        #expect(backend.operations == [.setContentSize(WinCoreGraphics.CGSize(width: 400, height: 300))])
        #expect(window.frame.size == WinCoreGraphics.CGSize(width: 400, height: 300))
        window.close()
    }

    @Test
    func contentViewFillsTheWindowWithoutFullSizeContent() {
        resetApplicationWindows()
        let (window, _) = makeWindow(styleMask: [.titled, .closable])
        let view = WinAppKit.NSView(frame: WinCoreGraphics.CGRect(x: 0, y: 0, width: 1, height: 1))

        window.contentView = view

        #expect(view.frame == WinCoreGraphics.CGRect(x: 0, y: 0, width: 480, height: 320))
        #expect(view.window === window)
        window.close()
    }

    @Test
    func initStoresTheConfigurationAndRegistersTheWindow() {
        resetApplicationWindows()
        let window = WinAppKit.NSWindow(
            contentRect: WinCoreGraphics.CGRect(x: 10, y: 20, width: 300, height: 200),
            styleMask: [.titled, .closable],
            backing: .buffered
        )

        #expect(window.frame == WinCoreGraphics.CGRect(x: 10, y: 20, width: 300, height: 200))
        #expect(window.styleMask == [.titled, .closable])
        #expect(window.backingType == .buffered)
        #expect(window.title == "")
        #expect(!window.isVisible)
        #expect(window.backend == nil)
        #expect(WinAppKit.NSApplication.shared.windows.contains { $0 === window })
        window.close()
    }

    @Test
    func headlessLifecycleKeepsVisibilityAndKeyStatusInSync() {
        resetApplicationWindows()
        let (window, backend) = makeWindow()

        window.makeKeyAndOrderFront(nil)
        #expect(window.isVisible && window.isKeyWindow)

        window.close()
        #expect(backend.operations.last == .close)
        #expect(!WinAppKit.NSApplication.shared.windows.contains { $0 === window })
    }

    @Test
    func contentViewStartsBelowTheTitlebarWithFullSizeContent() {
        resetApplicationWindows()
        let (window, _) = makeWindow(styleMask: [.titled, .closable, .fullSizeContentView])
        let view = WinAppKit.NSView(frame: WinCoreGraphics.CGRect(x: 0, y: 0, width: 1, height: 1))

        window.contentView = view

        #expect(view.frame == WinCoreGraphics.CGRect(x: 0, y: 38, width: 480, height: 282))
        window.close()
    }
}
