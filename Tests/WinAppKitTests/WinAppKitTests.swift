import Testing
import WinAppKit
#if canImport(Darwin)
import CoreGraphics
import AppKit
#else
import WinCoreGraphics
#endif

@Suite("WinAppKitTests")
struct WinAppKitTests {
    @Test
    func testWindowAndColorInitialization() {
        let origin = CGPoint(x: 0, y: 0)
        let size = CGSize(width: 800, height: 600)
        let rect = CGRect(origin: origin, size: size)
        #expect(rect.origin.x == 0)
        #expect(rect.size.width == 800)

        let color = NSColor.controlAccentColor
        #expect(color.cgColor.alpha == 1.0)
    }

    @Test
    @MainActor
    func testEventAndResponderChain() {
        let responder = NSResponder()
        #expect(responder.nextResponder == nil)
        
        let childResponder = NSResponder()
        childResponder.nextResponder = responder
        #expect(childResponder.nextResponder === responder)

        let event = NSEvent.mouseEvent(
            with: .leftMouseDown,
            location: CGPoint(x: 100, y: 150),
            modifierFlags: [],
            timestamp: 1.0,
            windowNumber: 1,
            context: nil,
            eventNumber: 1,
            clickCount: 1,
            pressure: 1.0
        )
        #expect(event != nil)
        #expect(event?.locationInWindow.x == 100)
        #expect(event?.locationInWindow.y == 150)
        #expect(event?.type == .leftMouseDown)
    }
}
