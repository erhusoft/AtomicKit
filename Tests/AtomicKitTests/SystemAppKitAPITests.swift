#if os(Windows)
import Testing
import WinSDK
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
import AtomicKitWin32

/// What the views ask of the system goes through the API of AppKit: the keys held down with `NSEvent.modifierFlags`,
/// the settings of accessibility with `NSWorkspace`, and the events that wait with `NSApplication.nextEvent`.
@MainActor @Suite(.serialized) struct SystemAppKitAPITests {
    @Test func theBackendAnswersForTheKeysAndTheSettings() {
        #expect(NSEvent.modifierFlagsSource != nil)
        #expect(NSWorkspace.accessibilityDisplay != nil)
        // Nobody presses keys while the tests run.
        #expect(NSEvent.modifierFlags.isEmpty)
        #expect(NSWorkspace.shared.accessibilityDisplayShouldDifferentiateWithoutColor
                == NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast)
        #expect(!NSWorkspace.shared.isSwitchControlEnabled)
    }

    @Test func theAppSaysItUpdatedWithTheNameOfAppKit() {
        #expect(NSApplication.didUpdateNotification.rawValue == "NSApplicationDidUpdateNotification")
    }

    @Test(.enabled(if: Desktop.isPresent)) func theLevelPutsTheWindowOverTheOthersOrNot() throws {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: [.titled],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let hwnd = try #require(window.hwnd)
        func isOnTop() -> Bool { GetWindowLongPtrW(hwnd, GWL_EXSTYLE) & LONG_PTR(WS_EX_TOPMOST) != 0 }
        #expect(!isOnTop())
        window.level = .floating
        #expect(isOnTop())
        window.level = .modalPanel
        #expect(isOnTop())
        window.level = .normal
        #expect(!isOnTop())
        #expect(window.mouseLocationOutsideOfEventStream == window.mouseLocationOutsideOfEventStream)
    }

    @Test(.enabled(if: Desktop.isPresent)) func aViewThatShowsWhatIsBehindTheWindowOpensTheStripOfTheSystem() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300), styleMask: [.titled, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 300))
        window.contentView = content
        let effect = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: 180, height: 300))
        content.addSubview(effect)
        #expect(window.requestedSidebarBackdropWidth == 180)
        effect.frame = NSRect(x: 0, y: 0, width: 220, height: 300)
        #expect(window.requestedSidebarBackdropWidth == 220)
        effect.blendingMode = .withinWindow
        #expect(window.requestedSidebarBackdropWidth == 0, "one that blends inside the window draws its own material")
        effect.blendingMode = .behindWindow
        #expect(window.requestedSidebarBackdropWidth == 220)
        effect.removeFromSuperview()
        #expect(window.requestedSidebarBackdropWidth == 0)
    }

    @Test(.enabled(if: Desktop.isPresent)) func aMoveOfThePointerThatWaitsIsFoundAndTaken() throws {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let hwnd = try #require(window.hwnd)
        let app = NSApplication.shared
        while app.nextEvent(matching: [.mouseMoved, .leftMouseDragged], until: nil, inMode: .default, dequeue: true) != nil {}

        PostMessageW(hwnd, UINT(WM_MOUSEMOVE), WPARAM(MK_LBUTTON), LPARAM((20 << 16) | 10))
        #expect(app.nextEvent(matching: .mouseMoved, until: nil, inMode: .default, dequeue: false) == nil,
                "a move with the button down is a drag")
        let waiting = try #require(app.nextEvent(matching: .leftMouseDragged, until: .distantPast, inMode: .default, dequeue: false))
        #expect(waiting.type == .leftMouseDragged)
        #expect(waiting.locationInWindow == NSPoint(x: 10, y: 20))
        #expect(app.nextEvent(matching: .leftMouseDragged, until: nil, inMode: .default, dequeue: true) != nil)
        #expect(app.nextEvent(matching: .leftMouseDragged, until: nil, inMode: .default, dequeue: false) == nil,
                "taken out of the queue")
        #expect(app.nextEvent(matching: .keyDown, until: nil, inMode: .default, dequeue: false) == nil)
    }
}
#endif
