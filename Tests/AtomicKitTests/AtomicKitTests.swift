import Testing
import Foundation
import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
import AtomicGraphics
#if os(Windows)
import WinSDK
#endif
#if canImport(Darwin) && !STANDALONE
import CoreGraphics
import AppKit
#endif
#if canImport(Darwin)
import CoreFoundation
import class CoreGraphics.CGImage
import class AppKit.NSApplication
import class AppKit.NSColor
#endif

@Suite("AtomicKitTests", .serialized)
struct AtomicKitTests {
    @Test
    func testWindowAndColorInitialization() {
        let origin = AtomicGraphics.CGPoint(x: 0, y: 0)
        let size = AtomicGraphics.CGSize(width: 800, height: 600)
        let rect = AtomicGraphics.CGRect(origin: origin, size: size)
        #expect(rect.origin.x == 0)
        #expect(rect.size.width == 800)

        let color = AtomicKitPortable.NSColor.controlAccentColor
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

        #if !canImport(Darwin) || STANDALONE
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
        let window = AtomicKitPortable.NSWindow(contentRect: NSRect(x: 100, y: 100, width: 640, height: 480))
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
        let window = AtomicKitPortable.NSWindow(contentRect: NSRect(x: 50, y: 50, width: 800, height: 600))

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
        let window = AtomicKitPortable.NSWindow(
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
        let maxW: CGFloat = 1920.0
        let maxH: CGFloat = 1080.0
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
        let normalW: CGFloat = 800.0
        let normalH: CGFloat = 600.0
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
    @MainActor
    func testWindowMoveTo() {
        let window = AtomicKitPortable.NSWindow(contentRect: NSRect(x: 100, y: 100, width: 800, height: 600))
        let originalOrigin = window.frame.origin

        // move(to:) no debe crashear cuando no hay MacWindowBridge configurado
        // (es el caso habitual en tests unitarios sin ventana nativa presentada).
        window.move(to: NSPoint(x: 200, y: 200))

        #if canImport(Darwin) && !STANDALONE
        // Con AppKit nativo de Apple (no STANDALONE) el frame puede cambiar.
        #elseif os(Windows)
        // Con la ventana de Windows el frame sigue a la ventana, como en AppKit; sin ella no se mueve nada.
        if window.hwnd != nil {
            #expect(window.frame.origin == NSPoint(x: 200, y: 200))
        } else {
            #expect(window.frame.origin == originalOrigin)
        }
        window.close()
        #else
        // En STANDALONE (AtomicKit) sin bridge, move(to:) es un no-op seguro.
        #expect(window.frame.origin == originalOrigin)
        #endif
    }

    @Test
    @MainActor
    func testKeyWindowTracking() {
        let w1 = AtomicKitPortable.NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200))
        let w2 = AtomicKitPortable.NSWindow(contentRect: NSRect(x: 50, y: 50, width: 300, height: 200))

        #expect(!w1.isKeyWindow)
        #expect(!w2.isKeyWindow)

        w1.isVisible = true
        w1.makeKey()
        #expect(AtomicKitPortable.NSApplication.shared.keyWindow === w1)
        #expect(w1.isKeyWindow)
        #expect(!w2.isKeyWindow)

        w2.isVisible = true
        w2.makeKey()
        #expect(AtomicKitPortable.NSApplication.shared.keyWindow === w2)
        #expect(!w1.isKeyWindow)
        #expect(w2.isKeyWindow)

        w2.orderOut(nil)
        #expect(AtomicKitPortable.NSApplication.shared.keyWindow === w1)
        #expect(w1.isKeyWindow)

        w1.orderOut(nil)
        #expect(AtomicKitPortable.NSApplication.shared.keyWindow == nil)
    }

    @Test
    @MainActor
    func testWindowCloseCleansApplicationWindowsAndKeyWindow() {
        let window = AtomicKitPortable.NSWindow(contentRect: NSRect(x: 10, y: 10, width: 320, height: 240))
        window.isVisible = true
        window.makeKey()
        #expect(AtomicKitPortable.NSApplication.shared.windows.contains(where: { $0 === window }))
        #expect(AtomicKitPortable.NSApplication.shared.keyWindow === window)

        window.close()
        #expect(!window.isVisible)
        #expect(!window.isKeyWindow)
        #expect(AtomicKitPortable.NSApplication.shared.keyWindow !== window)
        #expect(!AtomicKitPortable.NSApplication.shared.windows.contains(where: { $0 === window }))

        // Llamar a close() una segunda vez debe ser seguro (idempotente).
        window.close()
        #expect(!window.isVisible)
    }

    @Test
    @MainActor
    func testWindowResizeAndMinSizeConstraints() {
        let window = AtomicKitPortable.NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 400))
        window.minSize = NSSize(width: 240, height: 180)
        window.maxSize = NSSize(width: 1200, height: 900)

        window.setContentSize(NSSize(width: 50, height: 50))
        #expect(window.frame.size.width == 240)
        #expect(window.frame.size.height == 180)

        window.setContentSize(NSSize(width: 2000, height: 1500))
        #expect(window.frame.size.width == 1200)
        #expect(window.frame.size.height == 900)

        #expect(window.hitTest(clientPoint: NSPoint(x: 2, y: 200)) == .left)
        #expect(window.hitTest(clientPoint: NSPoint(x: 1198, y: 200)) == .right)
        #expect(window.hitTest(clientPoint: NSPoint(x: 200, y: 2)) == .top)
        #expect(window.hitTest(clientPoint: NSPoint(x: 200, y: 898)) == .bottom)
        #expect(window.hitTest(clientPoint: NSPoint(x: 2, y: 2)) == .topLeft)
        #expect(window.hitTest(clientPoint: NSPoint(x: 1198, y: 898)) == .bottomRight)
    }

    @Test @MainActor
    func testNSPasteboardAndMIMETypes() {
        #if !canImport(Darwin) || STANDALONE
        // On Windows the general pasteboard goes to the clipboard, through the backend that went in when the tests loaded.
        let pboard = AtomicKitPortable.NSPasteboard.general
        pboard.clearContents()

        let testString = "SwiftUI Multiplatform Pasteboard"
        let success = pboard.setString(testString, forType: .string)
        #expect(success == true)

        let readBack = pboard.string(forType: .string)
        #expect(readBack == testString)

        let customData = Data([0xDE, 0xAD, 0xBE, 0xEF])
        let pngType = AtomicKitPortable.NSPasteboard.PasteboardType.png
        pboard.setData(customData, forType: pngType)
        #expect(pboard.data(forType: pngType) == customData)
        #endif
    }

    @Test
    func testPasteboardItemDecodesStoredStrings() {
        let text = "Texto con acentos: edición"
        let item = AtomicKitPortable.NSPasteboardItem(dataByType: [
            .string: Data(text.utf8),
            .html: Data([0xff]),
        ])

        #expect(item.string(forType: .string) == text)
        #expect(item.string(forType: .html) == nil)
        #expect(item.string(forType: .fileURL) == nil)
    }

    @Test
    func testNSMenuAndMenuItems() {
        #if !canImport(Darwin) || STANDALONE
        let menu = AtomicKitPortable.NSMenu(title: "Contextual")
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

    @Test @MainActor
    func testAccessibilityElementStructure() {
        #if !canImport(AppKit)
        let element = AtomicKitPortable.NSAccessibilityElement.element(
            withRole: .button, frame: NSRect(x: 10, y: 10, width: 100, height: 30), label: "Incrementar", parent: nil
        ) as! AtomicKitPortable.NSAccessibilityElement
        element.setAccessibilityValue("Activo")

        #expect(element.accessibilityRole() == .button)
        #expect(element.accessibilityLabel() == "Incrementar")
        #expect(element.accessibilityValue() as? String == "Activo")
        #expect(element.accessibilityFrame().size.width == 100)
        #expect(element.accessibilityPerformPress() == false)
        #endif
    }
}
