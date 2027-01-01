import Testing
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
import AtomicGraphics

/// The pure part of `NSWindow.hitTest`: which chrome region a client point falls in, given the window size and whether
/// it is maximized. It does not depend on any native window.
@MainActor
@Suite("HeadlessHitTest", .serialized)
struct HeadlessHitTestTests {
    private func result(_ x: Double, _ y: Double, maximized: Bool = false) -> NSWindowHitTestResult {
        NSWindow.chromeHitTestResult(localX: x, localY: y, width: 480, height: 320, isMaximized: maximized)
    }

    @Test
    func cornersAreResizeCorners() {
        #expect(result(0, 0) == .topLeft)
        #expect(result(475, 0) == .topRight)
        #expect(result(0, 315) == .bottomLeft)
        #expect(result(475, 315) == .bottomRight)
    }

    @Test
    func edgesAreResizeEdges() {
        #expect(result(0, 160) == .left)
        #expect(result(475, 160) == .right)
        #expect(result(200, 2) == .top)
        #expect(result(200, 315) == .bottom)
    }

    @Test
    func titlebarOutsideTrafficLightsIsCaption() {
        #expect(result(200, 20) == .caption)
    }

    @Test
    func trafficLightsAreClient() {
        #expect(result(20, 20) == .client)
        #expect(result(40, 20) == .client)
        #expect(result(60, 20) == .client)
    }

    @Test
    func contentAreaIsClient() {
        #expect(result(200, 100) == .client)
        #expect(result(200, 40) == .client)
    }

    @Test
    func maximizedWindowHasNoResizeBorders() {
        #expect(result(0, 0, maximized: true) == .caption)
        #expect(result(0, 160, maximized: true) == .client)
        #expect(result(475, 160, maximized: true) == .client)
    }

    @Test
    func screenPointIsTranslatedIntoClientCoordinates() {
        let window = NSWindow(
            contentRect: CGRect(x: 100, y: 100, width: 480, height: 320),
            styleMask: [.titled]
        )
        window.backend = HeadlessWindowBackend()

        // Screen (100, 100) is client (0, 0): the top-left resize corner.
        #expect(window.hitTest(screenPoint: NSPoint(x: 100, y: 100)) == .topLeft)
        #expect(window.hitTest(clientPoint: NSPoint(x: 0, y: 0)) == .topLeft)
        window.close()
    }
}
