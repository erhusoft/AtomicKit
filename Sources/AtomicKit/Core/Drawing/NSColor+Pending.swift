#if !canImport(AppKit)
import Foundation

extension NSColor {
    /// The system color used for text in controls.
    public static let controlTextColor = labelColor
}
#endif
