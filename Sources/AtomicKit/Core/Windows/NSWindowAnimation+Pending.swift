#if !canImport(AppKit)
import Foundation
import AtomicGraphics
#if canImport(WinSDK)
import WinSDK
#endif

extension NSWindow {
    /// The opacity of the window, from 0 (invisible) to 1 (opaque): the fade of the sheets and alerts.
    ///
    /// - Note: Pending in AtomicKit: without a native window there is nothing to apply, and the value is kept for later reads.
    public var alphaValue: AtomicGraphics.CGFloat {
        get {
            AtomicKitPending.note("NSWindow.alphaValue")
            return pendingAlphaValue
        }
        set {
            AtomicKitPending.note("NSWindow.alphaValue")
            pendingAlphaValue = max(0, min(1, newValue))
            applyWindowAlpha()
        }
    }

    /// Applies the opacity to the native window: a value under 1 turns it into a layered window, so that Windows fades
    /// it with everything it shows, and 1 takes the style away again.
    ///
    /// - Note: Pending in AtomicKit: with a native window the opacity is applied at once.
    func applyWindowAlpha() {
        #if canImport(WinSDK)
        guard let hwnd else { return }
        let exStyle = GetWindowLongPtrW(hwnd, GWL_EXSTYLE)
        if pendingAlphaValue >= 1 {
            // Opaque again: the layered style would keep the window out of the DWM effects.
            SetWindowLongPtrW(hwnd, GWL_EXSTYLE, exStyle & ~LONG_PTR(WS_EX_LAYERED))
        } else {
            SetWindowLongPtrW(hwnd, GWL_EXSTYLE, exStyle | LONG_PTR(WS_EX_LAYERED))
            SetLayeredWindowAttributes(hwnd, 0, BYTE(AtomicGraphics.CGFloat(255) * pendingAlphaValue), UINT(LWA_ALPHA))
        }
        #endif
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
