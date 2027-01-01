#if os(Windows)
import Foundation
import Testing
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
@testable import AtomicKitWin32

/// A display link fires at each refresh of the screen, on the main thread, with the times of the frames, and stops when
/// it is paused or invalidated.
@MainActor @Suite(.serialized) struct DisplayLinkTests {
    /// Lets the main queue run for `seconds`: the test itself is a block of it.
    private func spin(_ seconds: Double) async throws {
        try await Task.sleep(for: .seconds(seconds))
    }

    @Test func firesAtTheRefreshOfTheScreen() async throws {
        let before = CADisplayLink.engine
        let engine = WindowsDisplayLinkEngine()
        CADisplayLink.engine = engine
        defer { CADisplayLink.engine = before }
        var stamps: [Double] = []
        var durations: [Double] = []
        let link = NSView(frame: .zero).displayLink { link in
            // On the main queue: in the app it is the main thread, but in the tests dispatch has that thread.
            dispatchPrecondition(condition: .onQueue(.main))
            stamps.append(link.timestamp)
            durations.append(link.targetTimestamp - link.timestamp)
        }
        link.add(to: .main, forMode: .common)
        let start = ProcessInfo.processInfo.systemUptime
        try await spin(0.5)
        link.invalidate()
        let count = stamps.count
        try await spin(0.1)
        #expect(stamps.count == count)
        let refresh = try #require(durations.first)
        // Half a second of a screen of 30 to 240 Hz, with some frames left out by a busy machine.
        #expect(refresh > 1.0 / 250 && refresh < 1.0 / 29)
        // The thread sees each refresh; the links get as many as the main queue takes, which in the tests is slow.
        #expect(Double(engine.refreshes) > 0.5 / refresh * 0.6)
        #expect(count > 0)
        #expect(zip(stamps, stamps.dropFirst()).allSatisfy { $0 < $1 })
        #expect(abs((stamps.first ?? 0) - start) < 0.2)
    }

    @Test func aPausedLinkDoesNotFire() async throws {
        let before = CADisplayLink.engine
        CADisplayLink.engine = WindowsDisplayLinkEngine()
        defer { CADisplayLink.engine = before }
        var count = 0
        let link = NSView(frame: .zero).displayLink { _ in count += 1 }
        link.isPaused = true
        link.add(to: .main, forMode: .common)
        try await spin(0.2)
        #expect(count == 0)
        link.isPaused = false
        try await spin(0.2)
        #expect(count > 0)
        link.invalidate()
    }
}
#endif
