#if !canImport(AppKit)
import Foundation

/// What wakes the display links at each refresh of the screen: the backend of the system.
package protocol DisplayLinkEngine: AnyObject {
    /// Starts calling `fire` of the links it is given, once per refresh, on the main thread.
    func start(_ link: CADisplayLink)
    func stop(_ link: CADisplayLink)
}

/// A timer that fires at each refresh of the screen, with the time of the frame being shown and of the next one
/// (`QuartzCore.CADisplayLink`). Made with ``NSView/displayLink(_:)``; it fires once added to a run loop, until it is
/// paused or invalidated.
@MainActor public final class CADisplayLink {
    /// The backend of the system: on Windows, a thread that waits for each composition of the desktop.
    package nonisolated(unsafe) static var engine: (any DisplayLinkEngine)?

    /// When the frame now on screen was shown, in the seconds of `ProcessInfo.systemUptime`.
    public private(set) var timestamp: TimeInterval = 0
    /// When the frame being made now will be shown.
    public private(set) var targetTimestamp: TimeInterval = 0
    /// The time between two refreshes of the screen.
    public private(set) var duration: TimeInterval = 1.0 / 60
    /// Whether it stops firing for a while.
    public var isPaused = false {
        didSet {
            guard isPaused != oldValue, isAdded, isValid else { return }
            if isPaused { Self.engine?.stop(self) } else { Self.engine?.start(self) }
        }
    }

    private var handler: ((CADisplayLink) -> Void)?
    private var isAdded = false
    private var isValid = true

    package init(handler: @escaping (CADisplayLink) -> Void) {
        self.handler = handler
    }

    /// Starts firing in `runloop`. As on the Mac, it fires on the main thread.
    public func add(to runloop: RunLoop, forMode mode: RunLoop.Mode) {
        guard isValid, !isAdded else { return }
        isAdded = true
        if !isPaused { Self.engine?.start(self) }
    }

    public func remove(from runloop: RunLoop, forMode mode: RunLoop.Mode) {
        guard isAdded else { return }
        isAdded = false
        Self.engine?.stop(self)
    }

    /// Stops it for good.
    public func invalidate() {
        guard isValid else { return }
        isValid = false
        if isAdded { Self.engine?.stop(self) }
        isAdded = false
        handler = nil
    }

    /// Called by the engine at each refresh.
    package func fire(timestamp: TimeInterval, duration: TimeInterval) {
        guard isValid, isAdded, !isPaused else { return }
        self.timestamp = timestamp
        self.duration = duration
        targetTimestamp = timestamp + duration
        handler?(self)
    }
}

extension NSView {
    /// A display link that calls `handler` at each refresh of the screen of the view (what AppKit gives as
    /// `displayLink(target:selector:)`, with a closure, as Windows has no selectors). Add it to the main run loop for it
    /// to fire.
    public func displayLink(_ handler: @escaping @MainActor (CADisplayLink) -> Void) -> CADisplayLink {
        CADisplayLink(handler: handler)
    }
}
#endif
