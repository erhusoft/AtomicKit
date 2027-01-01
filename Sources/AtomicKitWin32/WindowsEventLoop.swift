#if os(Windows)
import AtomicKitPortable
import Foundation
import WinSDK

@_silgen_name("_dispatch_get_main_queue_handle_4CF") private func mainQueueHandle() -> HANDLE?
@_silgen_name("_dispatch_main_queue_callback_4CF") private func runMainQueue(_ message: UnsafeMutableRawPointer?)

/// The loop that runs the messages of the windows, and also what waits in the main queue and in the run loop, such as
/// the timers of the animations: a loop of messages alone would never get to them.
@MainActor enum WindowsEventLoop {
    /// Runs while `isOpen` says so and the app does not quit. `takes` may keep a message for itself.
    static func run(while isOpen: () -> Bool, takes: (MSG) -> Bool = { _ in false }) {
        _ = precise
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

    /// Asks Windows to wake the app to the millisecond while it runs, as AppKit's run loop does on the Mac. Without it
    /// every wait of the process (this loop, `Task.sleep`, the timers of dispatch, `WM_TIMER`) lasts a whole tick of
    /// 15.6 ms, and a wait of 16.7 ms lasts 31. Since Windows 11 it is asked for this process only.
    private static let precise: Void = { timeBeginPeriod(1) }()

    /// Runs the timers whose time has come and what is in the queue. Returns when there is something next.
    @discardableResult static func runPending() -> Date? {
        RunLoop.main.limitDate(forMode: .default)
    }

    /// The seconds the events are told in, which are those of the animations.
    static var time: TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// The keys held down. Control does what Command does on the Mac.
    nonisolated static var modifiers: NSEventModifierFlags {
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

/// The settings of accessibility of Windows, for `NSWorkspace`.
final class Win32AccessibilityDisplay: NSWorkspaceAccessibilityDisplay {
    /// Whether Windows animations are turned off (`SPI_GETCLIENTAREAANIMATION`).
    var shouldReduceMotion: Bool {
        var enabled: WindowsBool = true
        guard SystemParametersInfoW(UINT(SPI_GETCLIENTAREAANIMATION), 0, &enabled, 0) else { return false }
        return !enabled.boolValue
    }

    /// Whether Windows transparency effects are turned off in Personalize settings.
    var shouldReduceTransparency: Bool {
        var value: DWORD = 1, size = DWORD(MemoryLayout<DWORD>.size)
        let key = Array("Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize".utf16) + [0]
        let name = Array("EnableTransparency".utf16) + [0]
        let currentUser = HKEY(bitPattern: UInt(0x8000_0001))
        let result = RegGetValueW(currentUser, key, name, DWORD(0x10), nil, &value, &size)
        return result == 0 && value == 0
    }

    /// Whether High Contrast mode is active (`SPI_GETHIGHCONTRAST`).
    var shouldIncreaseContrast: Bool {
        var hc = HIGHCONTRASTW()
        hc.cbSize = UINT(MemoryLayout<HIGHCONTRASTW>.size)
        guard SystemParametersInfoW(UINT(SPI_GETHIGHCONTRAST), hc.cbSize, &hc, 0) else { return false }
        return (hc.dwFlags & DWORD(HCF_HIGHCONTRASTON)) != 0
    }

    /// Windows has no setting of its own for it: High Contrast stands for it, as colors then say little.
    var shouldDifferentiateWithoutColor: Bool { shouldIncreaseContrast }

    /// The color filters of Windows are not read yet.
    var shouldInvertColors: Bool { false }

    /// Whether a screen reader is running (`SPI_GETSCREENREADER`).
    var isScreenReaderRunning: Bool {
        var running: WindowsBool = false
        guard SystemParametersInfoW(UINT(SPI_GETSCREENREADER), 0, &running, 0) else { return false }
        return running.boolValue
    }
}

extension NSCursor {
    /// Shows it. Windows has no hands that grab: the one that points stands for them.
    func show() {
        if let image, let handle = NSCursor.cursorHandle(of: image, hotSpot: hotSpot) {
            SetCursor(handle)
            return
        }
        let number: UInt = switch style {
        case .arrow: 32512
        case .iBeam: 32513
        case .pointingHand, .openHand, .closedHand: 32649
        case .resizeLeftRight: 32644
        case .resizeUpDown: 32645
        case .crosshair: 32515
        }
        SetCursor(LoadCursorW(nil, UnsafePointer<WCHAR>(bitPattern: number)))
    }

    private struct CursorCacheEntry {
        weak var image: NSImage?
        let handle: HCURSOR
        var lastUsed: UInt64
    }

    nonisolated(unsafe) private static var handles: [ObjectIdentifier: CursorCacheEntry] = [:]
    nonisolated(unsafe) private static var cursorTick: UInt64 = 0
    private static let maxCachedCursors = 64

    /// The cursor of Windows made of the pixels of an image, bounded and destroyed when the image is gone or evicted.
    /// The hot spot is in points from the top left of the image, as in AppKit; the one of Windows is in pixels.
    package static func cursorHandle(of image: NSImage, hotSpot: AtomicKitPortable.NSPoint) -> HCURSOR? {
        let key = ObjectIdentifier(image)
        cursorTick &+= 1
        if var kept = handles[key] {
            if kept.image === image {
                kept.lastUsed = cursorTick
                handles[key] = kept
                return kept.handle
            }
            DestroyIcon(kept.handle)
            handles[key] = nil
        }
        // Purge entries whose NSImage has been deallocated.
        if handles.count >= maxCachedCursors / 2 {
            for (k, entry) in handles where entry.image == nil {
                DestroyIcon(entry.handle)
                handles[k] = nil
            }
        }
        if handles.count >= maxCachedCursors,
           let oldest = handles.min(by: { $0.value.lastUsed < $1.value.lastUsed }) {
            DestroyIcon(oldest.value.handle)
            handles[oldest.key] = nil
        }
        let width = image.pixelsWide, height = image.pixelsHigh
        guard width > 0, height > 0 else { return nil }
        // The pixels of the image are red first; the ones of a cursor of Windows are blue first, and the alpha is
        // theirs, without multiplying. The mask is of zeros: the alpha of the color says what shows.
        var bgra = [UInt8](repeating: 0, count: width * height * 4)
        for index in stride(from: 0, to: bgra.count, by: 4) {
            bgra[index] = image.pixels[index + 2]
            bgra[index + 1] = image.pixels[index + 1]
            bgra[index + 2] = image.pixels[index]
            bgra[index + 3] = image.pixels[index + 3]
        }
        var info = BITMAPINFO()
        info.bmiHeader.biSize = UINT(MemoryLayout<BITMAPINFOHEADER>.size)
        info.bmiHeader.biWidth = LONG(width)
        info.bmiHeader.biHeight = -LONG(height)
        info.bmiHeader.biPlanes = 1
        info.bmiHeader.biBitCount = 32
        info.bmiHeader.biCompression = UINT(BI_RGB)
        var bits: UnsafeMutableRawPointer? = nil
        guard let color = CreateDIBSection(nil, &info, UINT(DIB_RGB_COLORS), &bits, nil, 0), let bits else {
            return nil
        }
        memcpy(bits, bgra, bgra.count)
        let zeros = [UInt8](repeating: 0, count: ((width + 15) / 8 * 4) * height)
        guard let mask = CreateBitmap(INT32(width), INT32(height), 1, 1, zeros) else {
            DeleteObject(color)
            return nil
        }
        let pixelsPerPoint = (x: image.size.width > 0 ? Double(width) / image.size.width : 1,
                              y: image.size.height > 0 ? Double(height) / image.size.height : 1)
        let spot = (x: min(max(0, hotSpot.x * pixelsPerPoint.x), Double(width - 1)),
                    y: min(max(0, hotSpot.y * pixelsPerPoint.y), Double(height - 1)))
        var icon = ICONINFO(fIcon: WindowsBool(false), xHotspot: UINT(spot.x), yHotspot: UINT(spot.y),
                            hbmMask: mask, hbmColor: color)
        let made = CreateIconIndirect(&icon)
        DeleteObject(mask)
        DeleteObject(color)
        guard let made else { return nil }
        handles[key] = CursorCacheEntry(image: image, handle: made, lastUsed: cursorTick)
        return made
    }
}
#endif
