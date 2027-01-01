import Foundation

/// What plays a haptic pattern (`AppKit.NSHapticFeedbackPerformer`).
public protocol NSHapticFeedbackPerformer: AnyObject {
    /// Plays `pattern` at `performanceTime`.
    func perform(_ pattern: NSHapticFeedbackManager.FeedbackPattern, performanceTime: NSHapticFeedbackManager.PerformanceTime)
}

/// Gives the performer of haptic patterns (`AppKit.NSHapticFeedbackManager`). Windows has no trackpad that plays them:
/// its performer plays nothing.
public final class NSHapticFeedbackManager {
    /// A pattern to feel (`AppKit.NSHapticFeedbackManager.FeedbackPattern`).
    public enum FeedbackPattern: Int, Sendable {
        case generic = 0
        case alignment = 1
        case levelChange = 2
    }

    /// When a pattern is played (`AppKit.NSHapticFeedbackManager.PerformanceTime`).
    public enum PerformanceTime: UInt, Sendable {
        case `default` = 0
        case now = 1
        case drawCompleted = 2
    }

    private final class Silent: NSHapticFeedbackPerformer {
        func perform(_ pattern: FeedbackPattern, performanceTime: PerformanceTime) {}
    }

    nonisolated(unsafe) private static let silent = Silent()

    /// The performer of the system.
    public static var defaultPerformer: any NSHapticFeedbackPerformer { silent }
}
