// SPDX-License-Identifier: Apache-2.0
#if os(Windows)
import AtomicKitPortable
import WinSDK

/// What a key of Windows is in an event of AppKit: the number the key has on a keyboard of the Mac, and the characters
/// AppKit gives it.
package enum WindowsKeys {
    /// Tells the monitors of the app that a modifier key went down or up, as AppKit does with a `flagsChanged` event.
    @MainActor package static func modifierChanged(_ key: WPARAM) {
        switch Int32(truncatingIfNeeded: key) {
        case VK_SHIFT, VK_CONTROL, VK_MENU, VK_LWIN, VK_RWIN, VK_CAPITAL: break
        default: return
        }
        let event = NSEvent(type: .flagsChanged, location: .zero, modifierFlags: WindowsEventLoop.modifiers,
                            timestamp: WindowsEventLoop.time, characters: "", keyCode: code(key))
        _ = NSEvent.throughLocalMonitors(event)
    }

    /// The characters of AppKit for the keys that type none, or that type a code (`NSUpArrowFunctionKey` and the rest).
    static func special(_ key: WPARAM) -> String? {
        switch Int32(truncatingIfNeeded: key) {
        case VK_UP: "\u{F700}"
        case VK_DOWN: "\u{F701}"
        case VK_LEFT: "\u{F702}"
        case VK_RIGHT: "\u{F703}"
        case VK_F1...VK_F12: String(UnicodeScalar(0xF704 + UInt32(key) - UInt32(VK_F1))!)
        case VK_INSERT: "\u{F727}"
        case VK_DELETE: "\u{F728}"
        case VK_HOME: "\u{F729}"
        case VK_END: "\u{F72B}"
        case VK_PRIOR: "\u{F72C}"
        case VK_NEXT: "\u{F72D}"
        case VK_BACK: "\u{7F}"
        case VK_RETURN: "\r"
        case VK_TAB: "\t"
        case VK_ESCAPE: "\u{1B}"
        default: nil
        }
    }

    /// The number of the key on a keyboard of the Mac (`kVK_ANSI_A` and the rest); 0xFFFF for a key the Mac has not.
    static func code(_ key: WPARAM) -> UInt16 {
        let key = Int32(truncatingIfNeeded: key)
        if let letter = letters[key] { return letter }
        return others[key] ?? 0xFFFF
    }

    /// The characters of the key with Shift as it is held and no other modifier, as the layout of the keyboard types them.
    static func ignoringModifiers(_ key: WPARAM, _ lParam: LPARAM) -> String? {
        if let special = special(key) { return special }
        var state = [UInt8](repeating: 0, count: 256)
        if GetKeyState(VK_SHIFT) < 0 { state[Int(VK_SHIFT)] = 0x80 }
        var buffer = [WCHAR](repeating: 0, count: 8)
        let scan = UINT((lParam >> 16) & 0xFF)
        // 0x4: the state of the keyboard does not change, so a dead key still waits for the key that follows it.
        let count = ToUnicode(UINT(key), scan, state, &buffer, Int32(buffer.count), 0x4)
        guard count > 0 else { return nil }
        return String(decoding: buffer[0..<Int(count)], as: UTF16.self)
    }

    /// The characters of a key that goes down: those it typed, or those of the key when Control made them a code, as
    /// Command does not change them on the Mac.
    static func typed(_ key: WPARAM, _ lParam: LPARAM, _ typed: [UInt16]) -> String? {
        if let special = special(key) { return special }
        let text = String(decoding: typed, as: UTF16.self)
        if !typed.isEmpty, text.unicodeScalars.allSatisfy({ $0.value >= 0x20 }) { return text }
        return ignoringModifiers(key, lParam)
    }

    private static let letters: [Int32: UInt16] = [
        0x41: 0x00, 0x53: 0x01, 0x44: 0x02, 0x46: 0x03, 0x48: 0x04, 0x47: 0x05, 0x5A: 0x06, 0x58: 0x07, 0x43: 0x08,
        0x56: 0x09, 0x42: 0x0B, 0x51: 0x0C, 0x57: 0x0D, 0x45: 0x0E, 0x52: 0x0F, 0x59: 0x10, 0x54: 0x11, 0x31: 0x12,
        0x32: 0x13, 0x33: 0x14, 0x34: 0x15, 0x36: 0x16, 0x35: 0x17, 0x39: 0x19, 0x37: 0x1A, 0x38: 0x1C, 0x30: 0x1D,
        0x4F: 0x1F, 0x55: 0x20, 0x49: 0x22, 0x50: 0x23, 0x4C: 0x25, 0x4A: 0x26, 0x4B: 0x28, 0x4E: 0x2D, 0x4D: 0x2E,
    ]

    private static let others: [Int32: UInt16] = [
        VK_OEM_PLUS: 0x18, VK_OEM_MINUS: 0x1B, VK_OEM_6: 0x1E, VK_OEM_4: 0x21, VK_RETURN: 0x24, VK_OEM_7: 0x27,
        VK_OEM_1: 0x29, VK_OEM_5: 0x2A, VK_OEM_COMMA: 0x2B, VK_OEM_2: 0x2C, VK_OEM_PERIOD: 0x2F, VK_TAB: 0x30,
        VK_SPACE: 0x31, VK_OEM_3: 0x32, VK_BACK: 0x33, VK_ESCAPE: 0x35,
        VK_F1: 0x7A, VK_F2: 0x78, VK_F3: 0x63, VK_F4: 0x76, VK_F5: 0x60, VK_F6: 0x61, VK_F7: 0x62, VK_F8: 0x64,
        VK_F9: 0x65, VK_F10: 0x6D, VK_F11: 0x67, VK_F12: 0x6F,
        VK_INSERT: 0x72, VK_HOME: 0x73, VK_PRIOR: 0x74, VK_DELETE: 0x75, VK_END: 0x77, VK_NEXT: 0x79,
        VK_LEFT: 0x7B, VK_RIGHT: 0x7C, VK_DOWN: 0x7D, VK_UP: 0x7E,
    ]
}
#endif
