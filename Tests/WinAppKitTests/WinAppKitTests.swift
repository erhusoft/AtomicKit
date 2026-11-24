import Testing
import WinAppKit
import WinCoreGraphics
#if canImport(Darwin)
#if canImport(CoreGraphics)
import CoreGraphics
#elseif canImport(WinCoreGraphics)
import WinCoreGraphics
#endif
import AppKit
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

    @Test
    @MainActor
    func testWindowRenderTargetLifecycle() {
        #if canImport(Darwin)
        let window = AppKit.NSWindow(contentRect: NSRect(x: 100, y: 100, width: 640, height: 480), styleMask: [.titled], backing: .buffered, defer: false)
        #else
        let window = WinAppKit.NSWindow(contentRect: NSRect(x: 100, y: 100, width: 640, height: 480))
        #endif
        let target = D2DVirtualRenderTarget(size: CGSize(width: 640, height: 480))
        window.renderTarget = target
        #expect(window.renderTarget != nil)
        #expect(window.renderTarget?.endDraw() == true)

        window.renderTarget?.beginDraw()
        window.renderTarget?.resize(size: CGSize(width: 800, height: 600))
        #expect(target.size.width == 800)
        _ = window.renderTarget?.endDraw()
    }

    @Test
    @MainActor
    func testWindowWithDirect2DNativeRenderTarget() {
        #if canImport(Darwin)
        let window = AppKit.NSWindow(contentRect: NSRect(x: 50, y: 50, width: 800, height: 600), styleMask: [.titled], backing: .buffered, defer: false)
        #else
        let window = WinAppKit.NSWindow(contentRect: NSRect(x: 50, y: 50, width: 800, height: 600))
        #endif

        var dummyHwnd: Int = 9999
        withUnsafeMutablePointer(to: &dummyHwnd) { ptr in
            let dummyPtr = UnsafeMutableRawPointer(ptr)
            let nativeTarget = D2DNativeRenderTarget(hwnd: dummyPtr, size: CGSize(width: 800, height: 600))
            #expect(nativeTarget != nil)

            window.renderTarget = nativeTarget
            #expect(window.renderTarget != nil)

            window.renderTarget?.beginDraw()
            window.renderTarget?.clear(color: CGColor(red: 1.0, green: 0.0, blue: 0.0, alpha: 1.0))
            window.renderTarget?.resize(size: CGSize(width: 1024, height: 768))
            window.renderTarget?.executeCommands()
            let success = window.renderTarget?.endDraw()
            #expect(success == true)
        }
    }
}
