import Testing
import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
import AtomicGraphics

/// Direct checks of `NSWindow` behaviour that the headless suite did not cover yet: key-window handling, hiding,
/// the maximum size and the content view frame. Each test starts from an empty application window list.
@MainActor
@Suite("HeadlessWindowCoverage", .serialized)
struct HeadlessWindowCoverageTests {
    private func resetApplicationWindows() {
        for window in AtomicKitPortable.NSApplication.shared.windows {
            window.close()
        }
    }

    private func makeWindow(
        styleMask: AtomicKitPortable.NSWindowStyleMask = [.titled, .closable, .resizable, .miniaturizable]
    ) -> (AtomicKitPortable.NSWindow, AtomicKitPortable.HeadlessWindowBackend) {
        let window = AtomicKitPortable.NSWindow(
            contentRect: AtomicGraphics.CGRect(x: 100, y: 100, width: 480, height: 320),
            styleMask: styleMask
        )
        let backend = AtomicKitPortable.HeadlessWindowBackend()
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
        #expect(AtomicKitPortable.NSApplication.shared.keyWindow === second)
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
        #expect(AtomicKitPortable.NSApplication.shared.keyWindow === first)
        first.close()
        second.close()
    }

    @Test
    func setContentSizeClampsToMaximumSize() {
        resetApplicationWindows()
        let (window, backend) = makeWindow()
        window.maxSize = AtomicGraphics.CGSize(width: 400, height: 300)

        window.setContentSize(AtomicGraphics.CGSize(width: 1000, height: 1000))

        #expect(backend.operations == [.setContentSize(AtomicGraphics.CGSize(width: 400, height: 300))])
        #expect(window.frame.size == AtomicGraphics.CGSize(width: 400, height: 300))
        window.close()
    }

    @Test
    func contentViewFillsTheWindowWithoutFullSizeContent() {
        resetApplicationWindows()
        let (window, _) = makeWindow(styleMask: [.titled, .closable])
        let view = AtomicKitPortable.NSView(frame: AtomicGraphics.CGRect(x: 0, y: 0, width: 1, height: 1))

        window.contentView = view

        #expect(view.frame == AtomicGraphics.CGRect(x: 0, y: 0, width: 480, height: 320))
        #expect(view.window === window)
        window.close()
    }

    @Test
    func initStoresTheConfigurationAndRegistersTheWindow() {
        resetApplicationWindows()
        let window = AtomicKitPortable.NSWindow(
            contentRect: AtomicGraphics.CGRect(x: 10, y: 20, width: 300, height: 200),
            styleMask: [.titled, .closable],
            backing: .buffered
        )

        #expect(window.frame == AtomicGraphics.CGRect(x: 10, y: 20, width: 300, height: 200))
        #expect(window.styleMask == [.titled, .closable])
        #expect(window.backingType == .buffered)
        #expect(window.title == "")
        #expect(!window.isVisible)
        // A window made without a backend has none, or on Windows the one of its HWND.
        #expect(window.backend.map { $0.hostsNativeWindow } ?? true)
        #expect(AtomicKitPortable.NSApplication.shared.windows.contains { $0 === window })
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
        #expect(!AtomicKitPortable.NSApplication.shared.windows.contains { $0 === window })
    }

    @Test
    func contentViewStartsBelowTheTitlebarWithFullSizeContent() {
        resetApplicationWindows()
        let (window, _) = makeWindow(styleMask: [.titled, .closable, .fullSizeContentView])
        let view = AtomicKitPortable.NSView(frame: AtomicGraphics.CGRect(x: 0, y: 0, width: 1, height: 1))

        window.contentView = view

        #expect(view.frame == AtomicGraphics.CGRect(x: 0, y: 38, width: 480, height: 282))
        window.close()
    }
}
