import Testing
import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif

@MainActor private final class TerminationDelegate: NSApplicationDelegate {
    var answer = false
    var sender: NSApplication?

    func applicationDidFinishLaunching(_ notification: Any) {}

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        self.sender = sender
        return answer
    }
}

@MainActor private final class DefaultTerminationDelegate: NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Any) {}
}

@Suite @MainActor struct WindowTerminationPolicyTests {
    @Test func hiddenWindowsAndPopoversDoNotKeepTheAppOpen() {
        let remaining = [
            WindowTerminationState(kind: .document, isVisible: false, isMiniaturized: false),
            WindowTerminationState(kind: .auxiliary, isVisible: true, isMiniaturized: false)
        ]
        #expect(shouldTerminateAfterClosingWindow(remaining: remaining) { true })
        #expect(!shouldTerminateAfterClosingWindow(remaining: remaining) { false })
    }

    @Test func aMinimizedWindowKeepsTheAppOpen() {
        let remaining = [WindowTerminationState(kind: .document, isVisible: false, isMiniaturized: true)]
        #expect(!shouldTerminateAfterClosingWindow(remaining: remaining) { true })
    }

    @Test func delegateReceivesTheApplicationAndControlsTermination() {
        let app = NSApplication.shared
        let delegate = TerminationDelegate()
        #expect(!app.shouldTerminateAfterLastWindowClosed(delegate: delegate, fallback: true))
        #expect(delegate.sender === app)
        delegate.answer = true
        #expect(app.shouldTerminateAfterLastWindowClosed(delegate: delegate, fallback: false))
    }

    @Test func aDelegateWithoutTheMethodUsesTheFallback() {
        let app = NSApplication.shared
        let delegate = DefaultTerminationDelegate()
        #expect(!app.shouldTerminateAfterLastWindowClosed(delegate: delegate, fallback: false))
        #expect(app.shouldTerminateAfterLastWindowClosed(delegate: delegate, fallback: true))
    }
}
