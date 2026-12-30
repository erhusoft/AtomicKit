#if !canImport(AppKit)
import Foundation
import AtomicGraphics

extension NSFont {
    /// Returns the system font size for a control size category (`AppKit.NSFont.systemFontSize(for:)`).
    public static func systemFontSize(for controlSize: NSControl.ControlSize) -> AtomicGraphics.CGFloat {
        switch controlSize {
        case .mini: return 9
        case .small: return 11
        case .regular, .large: return 13
        case .extraLarge: return 15
        }
    }
}
#endif
