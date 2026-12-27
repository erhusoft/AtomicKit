#if !canImport(AppKit)
import Foundation
import AtomicGraphics

extension NSFont {
    /// Returns the system font size for a control size category.
    ///
    /// - Note: Pending in AtomicKit: Returns a readable default until system font metrics are wired up.
    public static func systemFontSize(for controlSize: NSControl.ControlSize) -> AtomicGraphics.CGFloat {
        AtomicKitPending.note("NSFont.systemFontSize(for:)")
        return 13
    }
}
#endif
