#if os(Windows)
import Testing
import WinSDK
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
import AtomicKitWin32

/// The cursor of an image keeps its hot spot where AppKit puts it, and the modifier keys reach the monitors of the app
/// as AppKit's `flagsChanged` events.
@MainActor @Suite(.serialized) struct CursorAndModifierKeysTests {
    @Test func theHotSpotCountsInPointsFromTheTopLeft() throws {
        // 16 by 16 points drawn at twice as many pixels, as ImageRenderer makes the pictures of the pointer.
        let image = NSImage(pixels: [UInt8](repeating: 255, count: 32 * 32 * 4), pixelsWide: 32, pixelsHigh: 32,
                            size: NSSize(width: 16, height: 16))
        let handle = try #require(NSCursor.cursorHandle(of: image, hotSpot: NSPoint(x: 4, y: 2)))
        var info = ICONINFO()
        #expect(GetIconInfo(handle, &info))
        if let mask = info.hbmMask { DeleteObject(mask) }
        if let color = info.hbmColor { DeleteObject(color) }
        #expect(info.xHotspot == 8)
        #expect(info.yHotspot == 4)
    }

    @Test func aModifierKeyTellsTheMonitorsItChanged() {
        var heard: [NSEvent.EventType] = []
        let monitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { event in
            heard.append(event.type)
            return event
        }
        defer { NSEvent.removeMonitor(monitor) }
        WindowsKeys.modifierChanged(WPARAM(VK_SHIFT))
        WindowsKeys.modifierChanged(WPARAM(0x41)) // A is no modifier.
        #expect(heard == [.flagsChanged])
    }
}
#endif
