#if !canImport(AppKit)
import Foundation

// The colors of the system that text fields draw with, as macOS 15 resolves them in sRGB in the light and the dark
// look.
extension NSColor {
    /// The color of the text of controls (`AppKit.NSColor.controlTextColor`): the one of labels.
    public static let controlTextColor = labelColor

    /// The color of the text a text view holds (`AppKit.NSColor.textColor`).
    public static let textColor = NSColor(light: (0, 0, 0, 1), dark: (1, 1, 1, 1))

    /// The color behind the text of text fields and views (`AppKit.NSColor.textBackgroundColor`).
    public static let textBackgroundColor = NSColor(light: (1, 1, 1, 1), dark: (0.118, 0.118, 0.118, 1))

    /// The color of the text a field shows while it is empty (`AppKit.NSColor.placeholderTextColor`).
    public static let placeholderTextColor = NSColor(light: (0, 0, 0, 0.247), dark: (1, 1, 1, 0.247))

    /// The color of the text of a control that is turned off (`AppKit.NSColor.disabledControlTextColor`).
    public static let disabledControlTextColor = NSColor(light: (0, 0, 0, 0.247), dark: (1, 1, 1, 0.247))

    /// The color of text on the accent color of a selection (`AppKit.NSColor.alternateSelectedControlTextColor`).
    public static let alternateSelectedControlTextColor = NSColor(red: 1, green: 1, blue: 1)

    // The plain colors, with the components AppKit gives them.
    /// Red (`AppKit.NSColor.red`).
    public static let red = NSColor(red: 1, green: 0, blue: 0)
    /// Green (`AppKit.NSColor.green`).
    public static let green = NSColor(red: 0, green: 1, blue: 0)
    /// Blue (`AppKit.NSColor.blue`).
    public static let blue = NSColor(red: 0, green: 0, blue: 1)
    /// Yellow (`AppKit.NSColor.yellow`).
    public static let yellow = NSColor(red: 1, green: 1, blue: 0)
    /// Cyan (`AppKit.NSColor.cyan`).
    public static let cyan = NSColor(red: 0, green: 1, blue: 1)
    /// Magenta (`AppKit.NSColor.magenta`).
    public static let magenta = NSColor(red: 1, green: 0, blue: 1)
    /// Orange (`AppKit.NSColor.orange`).
    public static let orange = NSColor(red: 1, green: 0.5, blue: 0)
    /// Purple (`AppKit.NSColor.purple`).
    public static let purple = NSColor(red: 0.5, green: 0, blue: 0.5)
    /// Brown (`AppKit.NSColor.brown`).
    public static let brown = NSColor(red: 0.6, green: 0.4, blue: 0.2)
    /// Gray (`AppKit.NSColor.gray`).
    public static let gray = NSColor(white: 0.5, alpha: 1)
    /// Dark gray (`AppKit.NSColor.darkGray`).
    public static let darkGray = NSColor(white: 1.0 / 3, alpha: 1)
    /// Light gray (`AppKit.NSColor.lightGray`).
    public static let lightGray = NSColor(white: 2.0 / 3, alpha: 1)
}
#endif
