import Foundation
import AtomicGraphics

/// A window backend that records the surface operations it receives instead of drawing anything.
///
/// It exists so the window logic can be tested on any platform, without a native window: the tests check the sequence
/// of operations the window requested.
@MainActor
package final class HeadlessWindowBackend: WindowBackend {
    /// One recorded surface operation, in the order it was requested.
    package enum Operation: Equatable, Sendable {
        case present
        case close
        case move(NSPoint)
        case setContentSize(NSSize)
        case miniaturize
        case zoom
    }

    /// The operations received so far, oldest first.
    package private(set) var operations: [Operation] = []

    package init() {}

    package func present() {
        operations.append(.present)
    }

    package func close() {
        operations.append(.close)
    }

    package func move(to point: NSPoint) {
        operations.append(.move(point))
    }

    package func setContentSize(_ size: NSSize) {
        operations.append(.setContentSize(size))
    }

    package func miniaturize() {
        operations.append(.miniaturize)
    }

    package func zoom() {
        operations.append(.zoom)
    }
}
