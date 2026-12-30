#if !canImport(AppKit)
import Foundation

/// The raw command sent to the find panel.
///
/// AppKit also accepts raw values without a named case, including the value
/// CodeEdit uses to open the find-and-replace interface.
public struct NSFindPanelAction: RawRepresentable, Hashable, Sendable {
    /// The numeric command tag.
    public let rawValue: UInt

    /// Creates a command from its tag.
    public init?(rawValue: UInt) {
        self.rawValue = rawValue
    }

    private init(tag: UInt) {
        rawValue = tag
    }

    /// Shows the find panel.
    public static let showFindPanel = Self(tag: 1)

    /// Finds the next match.
    public static let next = Self(tag: 2)

    /// Finds the preceding match.
    public static let previous = Self(tag: 3)

    /// Uses the selection as the search string.
    public static let setFindString = Self(tag: 7)
}
#endif
