#if canImport(Darwin)
import Testing
import Foundation
import WinAppKit
import WinCoreGraphics
import CoreFoundation
import class CoreGraphics.CGImage
import class AppKit.NSApplication
import class AppKit.NSColor

/// Native AppKit integration for macOS only: it needs the real `NSWindow` and bitmap of AppKit. It is kept out of the
/// headless suite (`WinAppKitTests`), which does not depend on any native framework.
@Suite("WinAppKitNativeMac", .serialized)
struct WinAppKitNativeMacTests {
@Test
@MainActor
func testMacNativeWindowControlLifecycle() {
    let title = "WinAppKitIntegration-\(UUID().uuidString)"
    let window = WinAppKit.NSWindow(
        contentRect: NSRect(x: 100, y: 100, width: 480, height: 320),
        styleMask: [.titled, .closable, .resizable, .miniaturizable]
    )
    window.title = title
    window.contentView = WinAppKit.NSView(frame: NSRect(x: 0, y: 0, width: 480, height: 320))
    defer { window.close() }

    window.makeKeyAndOrderFront(nil)
    guard let nativeWindow = AppKit.NSApplication.shared.windows.first(where: { $0.title == title }) else {
        Issue.record("The WinAppKit bridge did not create its native NSWindow")
        return
    }

    #expect(nativeWindow.isVisible)
    #expect(nativeWindow.backgroundColor.isEqual(AppKit.NSColor.windowBackgroundColor))
    #expect(nativeWindow.contentView?.layer?.isOpaque == false)
    guard let layerContents = nativeWindow.contentView?.layer?.contents else {
        Issue.record("The native hosting view did not produce a bitmap")
        return
    }
    let image = layerContents as! CoreGraphics.CGImage
    guard let imageData = image.dataProvider?.data,
          let pixels = CFDataGetBytePtr(imageData) else {
        Issue.record("The native hosting view did not produce a bitmap")
        return
    }
    let bottomRightAlphaIndex = (image.height - 1) * image.bytesPerRow + (image.width - 1) * 4 + 3
    #expect(pixels[bottomRightAlphaIndex] == 0)

    window.zoom(nil)
    #expect(nativeWindow.isZoomed)
    window.zoom(nil)
    #expect(!nativeWindow.isZoomed)

    window.miniaturize(nil)
    let miniaturizeDeadline = Date().addingTimeInterval(2)
    while !nativeWindow.isMiniaturized && Date() < miniaturizeDeadline {
        RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.02))
    }
    #expect(nativeWindow.isMiniaturized)
    nativeWindow.deminiaturize(nil)
    let restoreDeadline = Date().addingTimeInterval(2)
    while nativeWindow.isMiniaturized && Date() < restoreDeadline {
        RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.02))
    }
    #expect(!nativeWindow.isMiniaturized)

    window.close()
    #expect(!nativeWindow.isVisible)
    #expect(window.macBridge == nil)
}
}
#endif
