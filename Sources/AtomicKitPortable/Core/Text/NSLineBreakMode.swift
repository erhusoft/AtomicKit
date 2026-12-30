#if !canImport(AppKit)
import Foundation

/// How text wraps or truncates when it exceeds the line width.
public enum NSLineBreakMode: UInt, Sendable {
    /// Wraps at word boundaries.
    case byWordWrapping = 0
    /// Wraps at character boundaries.
    case byCharWrapping = 1
    /// Clips overflow.
    case byClipping = 2
    /// Truncates the start.
    case byTruncatingHead = 3
    /// Truncates the end.
    case byTruncatingTail = 4
    /// Truncates the middle.
    case byTruncatingMiddle = 5
}
#endif
