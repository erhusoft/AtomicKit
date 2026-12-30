#if !canImport(AppKit)
import Foundation

/// How the title bar is separated from adjacent content.
public enum NSTitlebarSeparatorStyle: Int, Sendable {
    /// Uses the appearance suited to the window.
    case automatic = 0
    /// Omits the separator.
    case none = 1
    /// Displays a separator line.
    case line = 2
    /// Displays a separator shadow.
    case shadow = 3
}
#endif
