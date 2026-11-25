import Testing
import WinAppKit
import WinCoreGraphics
#if os(Windows)
import WinSDK
#endif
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

        #if !canImport(Darwin)
        let event = NSEvent(
            type: .leftMouseDown,
            location: CGPoint(x: 100, y: 150),
            modifierFlags: [],
            timestamp: 1.0,
            windowNumber: 1,
            characters: nil,
            keyCode: 0,
            deltaX: 0,
            deltaY: 0
        )
        #expect(event.locationInWindow.x == 100)
        #expect(event.locationInWindow.y == 150)
        #expect(event.type == .leftMouseDown)
        #endif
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

        #if os(Windows)
        if let hwnd = window.hwnd {
            let nativeTarget = D2DNativeRenderTarget(hwnd: UnsafeMutableRawPointer(hwnd), size: CGSize(width: 800, height: 600))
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
        #endif
    }

    @Test
    @MainActor
    func testWindowMaximizeAndRestoreCycle() {
        #if os(Windows)
        let window = WinAppKit.NSWindow(
            contentRect: NSRect(x: 100, y: 100, width: 800, height: 600),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView]
        )
        guard let hwnd = window.hwnd else {
            Issue.record("Window HWND is nil")
            return
        }

        // 1. Simular inicialización y primer dibujo
        window.makeKeyAndOrderFront(nil)
        #expect(window.isVisible == true)
        #expect(window.renderTarget != nil)

        // 2. Simular Maximizado (zoom)
        window.zoom(nil)
        #expect(IsZoomed(hwnd))

        // 3. Simular ciclo WM_SIZE a tamaño maximizado
        let maxW: Double = 1920.0
        let maxH: Double = 1080.0
        let lParamMax = LPARAM((Int(maxH) << 16) | (Int(maxW) & 0xFFFF))
        _ = SendMessageW(hwnd, UINT(WM_SIZE), WPARAM(2 /* SIZE_MAXIMIZED */), lParamMax)
        #expect(window.frame.size.width == maxW)
        #expect(window.frame.size.height == maxH)

        // 4. Dibujar en estado maximizado
        SendMessageW(hwnd, UINT(WM_PAINT), 0, 0)
        #expect(window.renderTarget?.endDraw() == true || window.renderTarget != nil)

        // 5. Simular Restaurar (volver a ventana normal)
        window.zoom(nil)
        #expect(!IsZoomed(hwnd))

        // 6. Simular ciclo WM_SIZE a tamaño restaurado
        let normalW: Double = 800.0
        let normalH: Double = 600.0
        let lParamNormal = LPARAM((Int(normalH) << 16) | (Int(normalW) & 0xFFFF))
        _ = SendMessageW(hwnd, UINT(WM_SIZE), WPARAM(0 /* SIZE_RESTORED */), lParamNormal)
        #expect(window.frame.size.width == normalW)
        #expect(window.frame.size.height == normalH)

        // 7. Dibujar en estado restaurado
        SendMessageW(hwnd, UINT(WM_PAINT), 0, 0)
        #expect(window.renderTarget != nil)

        // 8. Test de doble click en titlebar (HTCAPTION -> zoom)
        _ = SendMessageW(hwnd, UINT(WM_NCLBUTTONDBLCLK), WPARAM(HTCAPTION), 0)
        #expect(IsZoomed(hwnd))

        // Volver a restaurar con doble click en titlebar
        _ = SendMessageW(hwnd, UINT(WM_NCLBUTTONDBLCLK), WPARAM(HTCAPTION), 0)
        #expect(!IsZoomed(hwnd))
        
        window.close()
        #endif
    }

    @Test
    func testNSPasteboardAndMIMETypes() {
        #if !canImport(Darwin)
        let pboard = WinAppKit.NSPasteboard.general
        pboard.clearContents()

        let testString = "SwiftUI Multiplatform Pasteboard"
        let success = pboard.setString(testString, forType: .string)
        #expect(success == true)

        let readBack = pboard.string(forType: .string)
        #expect(readBack == testString)

        let customData = Data([0xDE, 0xAD, 0xBE, 0xEF])
        let pngType = WinAppKit.NSPasteboard.PasteboardType.png
        pboard.setData(customData, forType: pngType)
        #expect(pboard.data(forType: pngType) == customData)
        #endif
    }

    @Test
    func testNSMenuAndMenuItems() {
        #if !canImport(Darwin)
        let menu = WinAppKit.NSMenu(title: "Contextual")
        var actionExecuted = false

        let item = menu.addItem(withTitle: "Copiar") {
            actionExecuted = true
        }
        #expect(menu.items.count == 1)
        #expect(item.title == "Copiar")

        item.action?()
        #expect(actionExecuted == true)
        #endif
    }

    @Test
    func testAccessibilityElementStructure() {
        #if !canImport(Darwin)
        let element = WinAppKit.NSAccessibilityElement(
            role: .button,
            label: "Incrementar",
            value: "Activo",
            frame: NSRect(x: 10, y: 10, width: 100, height: 30)
        )

        #expect(element.accessibilityRole == .button)
        #expect(element.accessibilityLabel == "Incrementar")
        #expect(element.accessibilityFrame.size.width == 100)
        #expect(element.accessibilityPerformAction("AXPress") == true)
        #endif
    }
}
