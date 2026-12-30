/// The parts of a window that matter when deciding whether the application has a window left.
public struct WindowTerminationState: Sendable {
    public enum Kind: Sendable {
        case document, auxiliary
    }

    public var kind: Kind
    public var isVisible: Bool
    public var isMiniaturized: Bool

    public init(kind: Kind, isVisible: Bool, isMiniaturized: Bool) {
        self.kind = kind
        self.isVisible = isVisible
        self.isMiniaturized = isMiniaturized
    }
}

/// A minimized document can be recovered from the taskbar. Auxiliary windows do not keep the app open.
public func shouldTerminateAfterClosingWindow(
    remaining: [WindowTerminationState], delegateDecision: () -> Bool
) -> Bool {
    guard !remaining.contains(where: { $0.kind == .document && ($0.isVisible || $0.isMiniaturized) }) else {
        return false
    }
    return delegateDecision()
}
