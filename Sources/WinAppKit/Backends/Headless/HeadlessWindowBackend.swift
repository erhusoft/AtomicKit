import Foundation
import WinCoreGraphics

/// A window backend that records the surface operations it receives instead of drawing anything.
///
/// It exists so the window logic can be tested on any platform, without a native window: the tests check the sequence
/// of operations the window requested.
public final class HeadlessWindowBackend: WindowBackend {
    /// One recorded surface operation, in the order it was requested.
    public enum Operation: Equatable, Sendable {
        case present
        case close
        case move(NSPoint)
        case setContentSize(NSSize)
        case miniaturize
        case zoom
    }

    /// The operations received so far, oldest first.
    public private(set) var operations: [Operation] = []

    public init() {}

    public func present() {
        operations.append(.present)
    }

    public func close() {
        operations.append(.close)
    }

    public func move(to point: NSPoint) {
        operations.append(.move(point))
    }

    public func setContentSize(_ size: NSSize) {
        operations.append(.setContentSize(size))
    }

    public func miniaturize() {
        operations.append(.miniaturize)
    }

    public func zoom() {
        operations.append(.zoom)
    }
}
