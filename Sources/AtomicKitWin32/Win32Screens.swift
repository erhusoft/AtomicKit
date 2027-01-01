#if os(Windows)
import AtomicKitPortable
import WinSDK

/// The monitors of the system, as `NSScreen`s.
enum Win32Screens {
    /// The monitor that has the taskbar (`NSScreen.main`).
    static func main() -> NSScreen? {
        let monitor = MonitorFromPoint(POINT(x: 0, y: 0), DWORD(MONITOR_DEFAULTTOPRIMARY))
        var info = MONITORINFO()
        info.cbSize = DWORD(MemoryLayout<MONITORINFO>.size)
        guard GetMonitorInfoW(monitor, &info) else { return nil }
        func rect(_ r: RECT) -> AtomicKitPortable.NSRect {
            AtomicKitPortable.NSRect(x: Double(r.left), y: Double(r.top), width: Double(r.right - r.left), height: Double(r.bottom - r.top))
        }
        return NSScreen(frame: rect(info.rcMonitor), visibleFrame: rect(info.rcWork),
                        scaleFactor: Double(max(GetDpiForSystem(), 96)) / 96, maximumFramesPerSecond: framesPerSecond(of: monitor))
    }

    /// How many times a second `monitor` is drawn, or 60 when the system does not say.
    static func framesPerSecond(of monitor: HMONITOR?) -> Int {
        var info = MONITORINFOEXW()
        info.cbSize = DWORD(MemoryLayout<MONITORINFOEXW>.size)
        let found = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: MONITORINFO.self, capacity: 1) { GetMonitorInfoW(monitor, $0) }
        }
        var mode = DEVMODEW()
        mode.dmSize = WORD(MemoryLayout<DEVMODEW>.size)
        let read = found
            ? withUnsafePointer(to: &info.szDevice) {
                $0.withMemoryRebound(to: WCHAR.self, capacity: 32) { EnumDisplaySettingsW($0, DWORD(bitPattern: -1), &mode) }
            }
            : EnumDisplaySettingsW(nil, DWORD(bitPattern: -1), &mode)
        // 0 and 1 stand for the default of the hardware.
        guard read, mode.dmDisplayFrequency > 1 else { return 60 }
        return Int(mode.dmDisplayFrequency)
    }
}
#endif
