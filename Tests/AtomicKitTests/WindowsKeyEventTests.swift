#if !canImport(AppKit)
import Testing
import WinSDK
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif

/// The keys of Windows reach the views as the keys of the Mac do in AppKit: with the number of the key on a keyboard
/// of the Mac, the characters AppKit gives it, and Control as Command.
@MainActor @Suite(.serialized, .enabled(if: Desktop.isPresent)) struct WindowsKeyEventTests {
    @MainActor private final class KeyRecorder: NSView {
        var events: [NSEvent] = []
        override func keyDown(with event: NSEvent) { events.append(event) }
        override func keyUp(with event: NSEvent) { events.append(event) }
    }

    /// Sends a key to the window with `held` down, and the characters it typed waiting, as Windows does.
    private func press(_ key: Int32, typing: String = "", holding held: [Int32] = [], in window: NSWindow) throws {
        let hwnd = try #require(window.hwnd)
        var saved = [UInt8](repeating: 0, count: 256)
        _ = GetKeyboardState(&saved)
        var state = saved
        for modifier in held { state[Int(modifier)] = 0x80 }
        _ = SetKeyboardState(&state)
        defer { _ = SetKeyboardState(&saved) }
        let scan = LPARAM(MapVirtualKeyW(UINT(key), 0)) << 16 | 1
        for unit in typing.utf16 { _ = PostMessageW(hwnd, UINT(WM_CHAR), WPARAM(unit), scan) }
        _ = SendMessageW(hwnd, UINT(WM_KEYDOWN), WPARAM(key), scan)
        _ = SendMessageW(hwnd, UINT(WM_KEYUP), WPARAM(key), scan | LPARAM(3) << 30)
    }

    private func recording() throws -> (NSWindow, KeyRecorder) {
        let recorder = KeyRecorder(frame: NSRect(x: 0, y: 0, width: 120, height: 120))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 120, height: 120), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = recorder
        _ = try #require(window.hwnd)
        return (window, recorder)
    }

    @Test func aTypedLetterComesWithItsCharactersAndTheNumberOfTheMac() throws {
        let (window, recorder) = try recording()
        defer { window.close() }
        try press(0x41, typing: "a", in: window)
        let down = try #require(recorder.events.first)
        #expect(down.type == .keyDown && down.characters == "a" && down.charactersIgnoringModifiers == "a")
        #expect(down.keyCode == 0x00) // kVK_ANSI_A
        let up = try #require(recorder.events.last)
        #expect(up.type == .keyUp && up.keyCode == 0x00 && up.charactersIgnoringModifiers == "a")
    }

    @Test func controlIsCommandAndLeavesTheCharactersOfTheKey() throws {
        let (window, recorder) = try recording()
        defer { window.close() }
        try press(0x4B, holding: [VK_CONTROL], in: window)
        let down = try #require(recorder.events.first)
        #expect(down.modifierFlags.contains(.command) && !down.modifierFlags.contains(.control))
        #expect(down.characters == "k" && down.charactersIgnoringModifiers == "k" && down.keyCode == 0x28)
    }

    @Test func shiftMakesTheCharactersIgnoringModifiersCapital() throws {
        let (window, recorder) = try recording()
        defer { window.close() }
        try press(0x4B, typing: "K", holding: [VK_SHIFT], in: window)
        let down = try #require(recorder.events.first)
        #expect(down.characters == "K" && down.charactersIgnoringModifiers == "K" && down.modifierFlags.contains(.shift))
    }

    @Test func theKeysThatTypeNothingComeWithTheCharactersOfAppKit() throws {
        let (window, recorder) = try recording()
        defer { window.close() }
        let keys: [(Int32, String, UInt16)] = [
            (VK_LEFT, "\u{F702}", 0x7B), (VK_UP, "\u{F700}", 0x7E), (VK_DELETE, "\u{F728}", 0x75),
            (VK_F1, "\u{F704}", 0x7A), (VK_HOME, "\u{F729}", 0x73), (VK_BACK, "\u{7F}", 0x33), (VK_ESCAPE, "\u{1B}", 0x35),
        ]
        for (key, _, _) in keys { try press(key, in: window) }
        let downs = recorder.events.filter { $0.type == .keyDown }
        try #require(downs.count == keys.count)
        for (event, (_, characters, code)) in zip(downs, keys) {
            #expect(event.characters == characters && event.charactersIgnoringModifiers == characters && event.keyCode == code)
        }
    }
}
#endif
