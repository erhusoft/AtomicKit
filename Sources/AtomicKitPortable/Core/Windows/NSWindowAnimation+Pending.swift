#if !canImport(AppKit)
import Foundation
import AtomicGraphics

extension NSWindow {
    /// The opacity of the window, from 0 (invisible) to 1 (opaque).
    public var alphaValue: AtomicGraphics.CGFloat {
        get { pendingAlphaValue }
        set {
            let target = max(0, min(1, newValue))
            #if os(Windows)
            if consumePendingAnimatorFlag() {
                let context = NSAnimationContext.current
                if context.duration > 0, backend?.hostsNativeWindow == true, isVisible, let platform = NSApplication.platform {
                    let start = pendingAlphaValue
                    context.beginTimedAnimation()
                    platform.animate(duration: context.duration) { [weak self] progress in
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
