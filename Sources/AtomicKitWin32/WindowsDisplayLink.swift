#if os(Windows)
import AtomicKitPortable
import CAtomicKitWin
import Foundation
import WinSDK

/// The display links of Windows: a thread waits for each refresh of the main screen (its vertical blank, in DXGI) and
/// wakes the links on the main thread with the time of that refresh. A refresh that comes while the main
/// thread has not yet taken the one before is left out, as `CVDisplayLink` does.
final class WindowsDisplayLinkEngine: DisplayLinkEngine, @unchecked Sendable {
    private let lock = NSLock()
    private var links: [ObjectIdentifier: CADisplayLink] = [:]
    private var thread: Thread?
    private var waiting = false
    /// How many refreshes of the screen the thread has seen.
    package private(set) var refreshes = 0

    func start(_ link: CADisplayLink) {
        lock.lock()
        links[ObjectIdentifier(link)] = link
        let needsThread = thread == nil
        if needsThread {
            let thread = Thread { [unowned self] in self.run() }
            thread.name = "AtomicKit display link"
            thread.qualityOfService = .userInteractive
            self.thread = thread
            thread.start()
        }
        lock.unlock()
    }

    func stop(_ link: CADisplayLink) {
        lock.lock()
        links[ObjectIdentifier(link)] = nil
        lock.unlock()
    }

    private func run() {
        var output = atkwin_vblank_open()
        defer { atkwin_vblank_close(output) }
        while true {
            lock.lock()
            if links.isEmpty {
                thread = nil
                lock.unlock()
                return
            }
            lock.unlock()
            // Without a screen (a remote session), or once the screens change, a frame of 60 Hz, and the screen again.
            if atkwin_vblank_wait(output) != 0 {
                Sleep(16)
                atkwin_vblank_close(output)
                output = atkwin_vblank_open()
            }
            let now = WindowsClock.uptime
            let duration = Self.refreshInterval
            lock.lock()
            refreshes += 1
            let send = !waiting
            if send { waiting = true }
            lock.unlock()
            guard send else { continue }
            DispatchQueue.main.async { [self] in
                MainActor.assumeIsolated {
                    lock.lock()
                    waiting = false
                    let current = Array(links.values)
                    lock.unlock()
                    for link in current { link.fire(timestamp: now, duration: duration) }
                }
            }
        }
    }

    /// The time between two refreshes of the main screen.
    private static var refreshInterval: TimeInterval {
        var mode = DEVMODEW()
        mode.dmSize = WORD(MemoryLayout<DEVMODEW>.size)
        guard EnumDisplaySettingsW(nil, DWORD(bitPattern: -1), &mode), mode.dmDisplayFrequency > 1 else { return 1.0 / 60 }
        return 1.0 / Double(mode.dmDisplayFrequency)
    }
}

/// A clock of the seconds of `ProcessInfo.systemUptime`, but to the microsecond: on Windows that one moves in steps
/// of 15.6 ms.
enum WindowsClock {
    private static let frequency: Double = {
        var value = LARGE_INTEGER()
        QueryPerformanceFrequency(&value)
        return Double(value.QuadPart)
    }()

    private static func counter() -> Double {
        var value = LARGE_INTEGER()
        QueryPerformanceCounter(&value)
        return Double(value.QuadPart) / frequency
    }

    /// What is added to the counter to be in the seconds of `systemUptime`, worked out once.
    private static let offset: Double = ProcessInfo.processInfo.systemUptime - counter()

    static var uptime: TimeInterval { counter() + offset }
}
#endif
