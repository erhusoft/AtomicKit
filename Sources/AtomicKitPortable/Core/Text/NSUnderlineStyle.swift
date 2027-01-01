#if !canImport(AppKit)
import Foundation

/// How a line under or through text is drawn (`AppKit.NSUnderlineStyle`), with the raw values of AppKit.
public struct NSUnderlineStyle: OptionSet, Hashable, Sendable {
    public let rawValue: Int

    public init(rawValue: Int) { self.rawValue = rawValue }

    /// A single line.
    public static let single = NSUnderlineStyle(rawValue: 0x01)
    /// A thick line.
    public static let thick = NSUnderlineStyle(rawValue: 0x02)
    /// Two lines.
    public static let double = NSUnderlineStyle(rawValue: 0x09)
    /// A line of dots.
    public static let patternDot = NSUnderlineStyle(rawValue: 0x100)
    /// A line of dashes.
    public static let patternDash = NSUnderlineStyle(rawValue: 0x200)
    /// Dashes and dots, one after the other.
    public static let patternDashDot = NSUnderlineStyle(rawValue: 0x300)
    /// A dash and two dots, again and again.
    public static let patternDashDotDot = NSUnderlineStyle(rawValue: 0x400)
    /// Only under the words, not under the spaces between them.
    public static let byWord = NSUnderlineStyle(rawValue: 0x8000)
}
#endif
