import Testing
import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
import AtomicGraphics

/// Behaviour of the headless window backend: the window forwards its surface operations to the backend and does not
/// touch any native window, so these tests run the same on macOS and Windows.
@MainActor
@Suite("HeadlessBackend", .serialized)
struct HeadlessBackendTests {
    private func makeWindow(
        width: Double = 480,
        height: Double = 320
    ) -> (AtomicKitPortable.NSWindow, AtomicKitPortable.HeadlessWindowBackend) {
        let window = AtomicKitPortable.NSWindow(
            contentRect: AtomicGraphics.CGRect(x: 100, y: 100, width: width, height: height),
            styleMask: [.titled, .closable, .resizable, .miniaturizable]
        )
        let backend = AtomicKitPortable.HeadlessWindowBackend()
        window.backend = backend
        return (window, backend)
    }

    @Test
    func presentIsRecordedAndMarksTheWindowVisible() {
        let (window, backend) = makeWindow()

        window.makeKeyAndOrderFront(nil)

        #expect(backend.operations == [.present])
        #expect(window.isVisible)
        #expect(window.isKeyWindow)
        window.close()
    }

    @Test
    func setContentSizeClampsToMinimumBeforeRecording() {
        let (window, backend) = makeWindow()

        window.setContentSize(AtomicGraphics.CGSize(width: 100, height: 100))

        #expect(backend.operations == [.setContentSize(AtomicGraphics.CGSize(width: 240, height: 180))])
        #expect(window.frame.size == AtomicGraphics.CGSize(width: 240, height: 180))
        window.close()
    }

    @Test
    func moveMiniaturizeZoomAndCloseAreRecordedInOrder() {
        let (window, backend) = makeWindow()
        window.makeKeyAndOrderFront(nil)

        window.move(to: AtomicGraphics.CGPoint(x: 20, y: 30))
        window.miniaturize(nil)
        window.zoom(nil)
        window.close()

        #expect(backend.operations == [
            .present,
            .move(AtomicGraphics.CGPoint(x: 20, y: 30)),
            .miniaturize,
            .zoom,
            .close,
        ])
        #expect(!AtomicKitPortable.NSApplication.shared.windows.contains { $0 === window })
    }

    @Test
    func moveIsRecordedEvenBeforeTheWindowIsShown() {
        let (window, backend) = makeWindow()

        window.move(to: AtomicGraphics.CGPoint(x: 5, y: 5))

        #expect(backend.operations == [.move(AtomicGraphics.CGPoint(x: 5, y: 5))])
        window.close()
    }
}
