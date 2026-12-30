#if !canImport(AppKit)
import Foundation
import AtomicGraphics
#if canImport(WinSDK)
import WinSDK
#endif

extension NSWindow {
    /// The opacity of the window, from 0 (invisible) to 1 (opaque).
    public var alphaValue: AtomicGraphics.CGFloat {
        get { pendingAlphaValue }
        set {
            let target = max(0, min(1, newValue))
            #if os(Windows)
            if consumePendingAnimatorFlag() {
                let context = NSAnimationContext.current
                if context.duration > 0, hwnd != nil, isVisible {
                    let start = pendingAlphaValue
                    context.beginTimedAnimation()
                    WindowsWindowAnimations.run(duration: context.duration) { [weak self] progress in
                        guard let self else { return }
                        self.pendingAlphaValue = start + (target - start) * progress
                        self.applyWindowAlpha()
                    } done: { [weak self] in
                        self?.pendingAlphaValue = target
                        self?.applyWindowAlpha()
                        context.finishTimedAnimation()
                    }
                    return
                }
            }
            #endif
            pendingAlphaValue = target
            applyWindowAlpha()
        }
    }

    /// Applies the opacity to the native window: a value under 1 turns it into a layered window, so that Windows fades
    /// it with everything it shows, and 1 takes the style away again.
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

    #if os(Windows)
    @MainActor private static var animatedWindows: Set<ObjectIdentifier> = []

    private func consumePendingAnimatorFlag() -> Bool {
        Self.animatedWindows.remove(ObjectIdentifier(self)) != nil
    }
    #endif

    /// Returns the proxy used to animate window property changes inside `NSAnimationContext.runAnimationGroup`.
    public func animator() -> Self {
        #if os(Windows)
        Self.animatedWindows.insert(ObjectIdentifier(self))
        #endif
        return self
    }
}
#endif
