#if os(Windows)
import Foundation
import WinSDK

@_silgen_name("_dispatch_get_main_queue_handle_4CF") private func mainQueueHandle() -> HANDLE?
@_silgen_name("_dispatch_main_queue_callback_4CF") private func runMainQueue(_ message: UnsafeMutableRawPointer?)

/// The loop that runs the messages of the windows, and also what waits in the main queue and in the run loop, such as
/// the timers of the animations: a loop of messages alone would never get to them.
@MainActor enum WindowsEventLoop {
    /// Runs while `isOpen` says so and the app does not quit. `takes` may keep a message for itself.
    static func run(while isOpen: () -> Bool, takes: (MSG) -> Bool = { _ in false }) {
        var message = MSG()
        while isOpen() {
            // As many as there are, but the timers have their turn too.
            for _ in 0..<64 {
                guard PeekMessageW(&message, nil, 0, 0, UINT(PM_REMOVE)) else { break }
                if message.message == UINT(WM_QUIT) {
                    // The loop around this one has to end too.
                    PostQuitMessage(Int32(truncatingIfNeeded: message.wParam))
                    return
                }
                if !takes(message) {
                    TranslateMessage(&message)
                    DispatchMessageW(&message)
                }
                guard isOpen() else { return }
            }
            NotificationCenter.default.post(name: NSApplication.didUpdateNotification, object: NSApplication.shared)
            let next = runPending()
            guard isOpen() else { return }
            let wait = next.map { DWORD(min(max(0, ($0.timeIntervalSinceNow * 1000).rounded(.up)), 60_000)) } ?? 60_000
            var handle = mainQueueHandle()
            let woke = MsgWaitForMultipleObjectsEx(handle == nil ? 0 : 1, &handle, wait, DWORD(QS_ALLINPUT), DWORD(MWMO_INPUTAVAILABLE))
            // Waiting for it takes the notice, so that the run loop would not see it.
            if handle != nil, woke == WAIT_OBJECT_0 { runMainQueue(nil) }
        }
    }

    /// Runs the timers whose time has come and what is in the queue. Returns when there is something next.
    @discardableResult static func runPending() -> Date? {
        RunLoop.main.limitDate(forMode: .default)
    }

    /// The seconds the events are told in, which are those of the animations.
    static var time: TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// The keys held down. Control does what Command does on the Mac.
    static var modifiers: NSEventModifierFlags {
        func isDown(_ key: Int32) -> Bool { GetKeyState(key) < 0 }
        var flags: NSEventModifierFlags = []
        if isDown(VK_SHIFT) { flags.insert(.shift) }
        if isDown(VK_CONTROL) { flags.insert(.command) }
        if isDown(VK_MENU) { flags.insert(.option) }
        if isDown(VK_LWIN) || isDown(VK_RWIN) { flags.insert(.control) }
        // The right Alt of many keyboards comes with a Control that nobody pressed.
        if isDown(VK_RMENU), isDown(VK_LCONTROL) { flags.remove([.command, .option]) }
        return flags
    }
}

/// Whether Windows is set to dark.
@MainActor enum WindowsAppearance {
    private(set) static var isDark = read()

    /// Reads the setting again, and returns whether it changed.
    static func update() -> Bool {
        let before = isDark
        isDark = read()
        return before != isDark
    }

    private static func read() -> Bool {
        var value: DWORD = 1, size = DWORD(MemoryLayout<DWORD>.size)
        let key = Array("Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize".utf16) + [0], name = Array("AppsUseLightTheme".utf16) + [0]
        let currentUser = HKEY(bitPattern: UInt(0x8000_0001))
        let result = RegGetValueW(currentUser, key, name, DWORD(0x10) /* RRF_RT_REG_DWORD */, nil, &value, &size)
        return result == 0 && value == 0
    }
}

/// What the views ask of the system.
@MainActor public enum WindowsKeyboard {
    /// The keys held down now.
    public static var modifiers: NSEventModifierFlags { WindowsEventLoop.modifiers }
    /// Whether Windows is set to dark.
    public static var isDark: Bool { WindowsAppearance.isDark }

    /// Whether Windows animations are turned off (`SPI_GETCLIENTAREAANIMATION`).
    public static var reduceMotion: Bool {
        var enabled: WindowsBool = true
        guard SystemParametersInfoW(UINT(SPI_GETCLIENTAREAANIMATION), 0, &enabled, 0) else { return false }
        return !enabled.boolValue
    }

    /// Whether Windows transparency effects are turned off in Personalize settings.
    public static var reduceTransparency: Bool {
        var value: DWORD = 1, size = DWORD(MemoryLayout<DWORD>.size)
        let key = Array("Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize".utf16) + [0]
        let name = Array("EnableTransparency".utf16) + [0]
        let currentUser = HKEY(bitPattern: UInt(0x8000_0001))
        let result = RegGetValueW(currentUser, key, name, DWORD(0x10), nil, &value, &size)
        return result == 0 && value == 0
    }

    /// Whether High Contrast mode is active (`SPI_GETHIGHCONTRAST`).
    public static var highContrast: Bool {
        var hc = HIGHCONTRASTW()
        hc.cbSize = UINT(MemoryLayout<HIGHCONTRASTW>.size)
        guard SystemParametersInfoW(UINT(SPI_GETHIGHCONTRAST), hc.cbSize, &hc, 0) else { return false }
        return (hc.dwFlags & DWORD(HCF_HIGHCONTRASTON)) != 0
    }

    /// Whether a screen reader is running (`SPI_GETSCREENREADER`).
    public static var screenReader: Bool {
        var running: WindowsBool = false
        guard SystemParametersInfoW(UINT(SPI_GETSCREENREADER), 0, &running, 0) else { return false }
        return running.boolValue
    }
}

extension NSCursor {
    /// Shows it. Windows has no hands that grab: the one that points stands for them.
    func show() {
        let number: UInt = switch style {
        case .arrow: 32512
        case .iBeam: 32513
        case .pointingHand, .openHand, .closedHand: 32649
        case .resizeLeftRight: 32644
        case .resizeUpDown: 32645
        }
        SetCursor(LoadCursorW(nil, UnsafePointer<WCHAR>(bitPattern: number)))
    }
}
#endif
