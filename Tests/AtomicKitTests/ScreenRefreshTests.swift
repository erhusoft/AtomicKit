#if os(Windows)
import Testing
import WinSDK
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
@testable import AtomicKitWin32

/// The main screen is the monitor of the system, drawn as many times a second as Windows says (AppKit's
/// `maximumFramesPerSecond`).
@MainActor @Suite struct ScreenRefreshTests {
    @Test func theMainScreenIsTheMonitorOfTheSystem() throws {
        // What the backend installs, without the rest of it.
        let before = NSScreen.mainScreenProvider
        NSScreen.mainScreenProvider = { Win32Screens.main() }
        defer { NSScreen.mainScreenProvider = before }
        let screen = try #require(NSScreen.main)
        var mode = DEVMODEW()
        mode.dmSize = WORD(MemoryLayout<DEVMODEW>.size)
        #expect(EnumDisplaySettingsW(nil, DWORD(bitPattern: -1), &mode))
        let expected = mode.dmDisplayFrequency > 1 ? Int(mode.dmDisplayFrequency) : 60
        #expect(screen.maximumFramesPerSecond == expected)
        #expect(screen.frame.width == CGFloat(GetSystemMetrics(SM_CXSCREEN)))
    }
}
#endif
