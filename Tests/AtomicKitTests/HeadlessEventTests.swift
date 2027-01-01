import Testing
@_spi(NativeWindowDrag) @testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
import AtomicGraphics

/// Event dispatch of `NSWindow.sendEvent(_:)` and the native drag request, checked without any native window.
@MainActor
@Suite("HeadlessEvents", .serialized)
struct HeadlessEventTests {
    /// A content view that records the events the window dispatches to it.
    private final class RecordingView: NSView {
        var received: [String] = []
        var lastLocation: NSPoint?

        override func mouseDown(with event: NSEvent) {
            received.append("mouseDown")
            lastLocation = event.locationInWindow
        }

        override func mouseUp(with event: NSEvent) {
            received.append("mouseUp")
        }

        override func mouseMoved(with event: NSEvent) {
            received.append("mouseMoved")
        }

        override func mouseDragged(with event: NSEvent) {
            received.append("mouseDragged")
        }

        override func scrollWheel(with event: NSEvent) {
            received.append("scrollWheel")
        }

        override func keyDown(with event: NSEvent) {
            received.append("keyDown")
        }

        override func keyUp(with event: NSEvent) {
            received.append("keyUp")
        }
    }

    private func makeWindowWithRecordingView() -> (NSWindow, RecordingView) {
        let window = NSWindow(
            contentRect: CGRect(x: 100, y: 100, width: 480, height: 320),
            styleMask: [.titled, .closable, .resizable, .miniaturizable]
        )
        window.backend = HeadlessWindowBackend()
        let view = RecordingView(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
        window.contentView = view
        return (window, view)
    }

    @Test
    func leftMouseDownReachesTheContentViewWithContentViewCoordinates() {
        let (window, view) = makeWindowWithRecordingView()

        window.sendEvent(NSEvent(type: .leftMouseDown, location: NSPoint(x: 10, y: 20)))

        #expect(view.received == ["mouseDown"])
        #expect(view.lastLocation == NSPoint(x: 10, y: 20))
        window.close()
    }

    @Test
    func keyAndScrollEventsReachTheContentView() {
        let (window, view) = makeWindowWithRecordingView()

        window.sendEvent(NSEvent(type: .keyDown, location: NSPoint(x: 0, y: 0), keyCode: 13))
        window.sendEvent(NSEvent(type: .keyUp, location: NSPoint(x: 0, y: 0), keyCode: 13))
        window.sendEvent(NSEvent(type: .scrollWheel, location: NSPoint(x: 0, y: 0), deltaY: 2))

        #expect(view.received == ["keyDown", "keyUp", "scrollWheel"])
        window.close()
    }

    @Test
    func leftMouseDraggedIsDispatchedAsMouseDragged() {
        let (window, view) = makeWindowWithRecordingView()

        window.sendEvent(NSEvent(type: .leftMouseDragged, location: NSPoint(x: 5, y: 5)))

        #expect(view.received == ["mouseDragged"])
        window.close()
    }

    @Test
    func sendEventWithoutContentViewDoesNothing() {
        let window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 480, height: 320),
            styleMask: [.titled]
        )
        window.backend = HeadlessWindowBackend()

        window.sendEvent(NSEvent(type: .leftMouseDown, location: NSPoint(x: 1, y: 1)))

        #expect(window.contentView == nil)
        window.close()
    }

    @Test
    func requestNativeWindowDragIsConsumedOnce() {
        let window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 480, height: 320),
            styleMask: [.titled]
        )
        window.backend = HeadlessWindowBackend()

        #expect(!window.consumeNativeWindowDragRequest())
        window.requestNativeWindowDrag()
        #expect(window.consumeNativeWindowDragRequest())
        #expect(!window.consumeNativeWindowDragRequest())
        window.close()
    }
}
