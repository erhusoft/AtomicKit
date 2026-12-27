#if !canImport(AppKit)
import Foundation
import AtomicGraphics

extension NSWindow {
    /// The opacity of the window.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    public var alphaValue: AtomicGraphics.CGFloat {
        get {
            AtomicKitPending.note("NSWindow.alphaValue")
            return pendingAlphaValue
        }
        set {
            AtomicKitPending.note("NSWindow.alphaValue")
            pendingAlphaValue = newValue
        }
    }

    /// Returns the proxy used to animate window property changes.
    ///
    /// - Note: Pending in AtomicKit: Returns the window so assignments can update stored state.
    public func animator() -> Self {
        AtomicKitPending.note("NSWindow.animator()")
        return self
    }
}
#endif
