#if canImport(AppKit)
import AppKit

// The sheets and alerts of the Mac, as the windows of AtomicKit show them on Windows: a sheet of the system hangs from
// the window it is over, and an alert is centered over it, over a dimmed backdrop that blocks the clicks outside.

/// The sheet window: it passes Escape to whoever shows it, so that the content of the sheet can close it.
@MainActor private final class ModalSheetWindow: AppKit.NSWindow {
    var onCancel: (() -> Void)?
    override var canBecomeKey: Bool { true }

    @objc override func cancelOperation(_ sender: Any?) {
        if let onCancel { onCancel() } else { super.cancelOperation(sender) }
    }
}

/// Dimmed modal backdrop over the parent window while a centered alert is shown: blocks outside clicks and beeps.
@MainActor private final class AlertBackdropWindow: AppKit.NSWindow {
    weak var alertWindow: AppKit.NSWindow?

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    override func mouseDown(with event: AppKit.NSEvent) {
        NSSound.beep()
        alertWindow?.makeKeyAndOrderFront(nil)
    }

    override func rightMouseDown(with event: AppKit.NSEvent) {
        NSSound.beep()
        alertWindow?.makeKeyAndOrderFront(nil)
    }

    override func otherMouseDown(with event: AppKit.NSEvent) {
        NSSound.beep()
        alertWindow?.makeKeyAndOrderFront(nil)
    }
}

/// The alerts being shown, with the backdrop of each one: the sheets of AppKit carry their own parent with them.
@MainActor private enum ModalAlerts {
    static let presentations = NSMapTable<AppKit.NSWindow, AlertPresentation>.weakToStrongObjects()
}

@MainActor private final class AlertPresentation {
    weak var parent: AppKit.NSWindow?
    var scrim: AlertBackdropWindow?
    var animates = true
    var handler: ((AppKit.NSApplication.ModalResponse) -> Void)?
}

extension AppKit.NSWindow {
    /// Makes the window that shows a sheet or an alert over another window: able to take the keyboard, and passing
    /// Escape to whoever shows it. An alert has no title bar of its own.
    public class func modalSheetWindow(contentRect: AppKit.NSRect, isAlert: Bool) -> AppKit.NSWindow {
        let styleMask: AppKit.NSWindow.StyleMask = isAlert ? [.titled, .fullSizeContentView] : [.titled, .docModalWindow]
        let window = ModalSheetWindow(contentRect: contentRect, styleMask: styleMask, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        return window
    }

    /// Gives the window the look of the dark or the light scheme of the system.
    public func setWindowAppearance(isDark: Bool) {
        appearance = AppKit.NSAppearance(named: isDark ? .darkAqua : .aqua)
    }

    /// Shows `sheet` over this window: a sheet hangs from the top of the content of this window, which takes no input
    /// while it is there, and goes with it when it moves; an alert is centered over it, over a dimmed backdrop that
    /// blocks the clicks outside, and does not go with Escape or a click outside. `animates` says whether it comes in
    /// with a fade and, the alert, with a scale.
    public func presentSheet(_ sheet: AppKit.NSWindow, isAlert: Bool = false, animates: Bool = true,
                             onCancel: (() -> Void)? = nil,
                             completionHandler handler: ((AppKit.NSApplication.ModalResponse) -> Void)? = nil) {
        guard let sheet = sheet as? ModalSheetWindow else { return }
        if isAlert {
            presentAlert(sheet, animates: animates, handler: handler)
        } else {
            sheet.onCancel = onCancel
            beginSheet(sheet) { response in handler?(response) }
        }
    }

    /// Takes `sheet` off this window with its ending animation, and tells whoever began it.
    public func dismissSheet(_ sheet: AppKit.NSWindow, returnCode: AppKit.NSApplication.ModalResponse = .cancel) {
        if attachedSheet === sheet {
            endSheet(sheet, returnCode: returnCode)
        } else if let presentation = ModalAlerts.presentations.object(forKey: sheet) {
            ModalAlerts.presentations.removeObject(forKey: sheet)
            dismissAlert(sheet, presentation: presentation, returnCode: returnCode)
        }
    }

    /// Puts the sheet or the alert at `size`, without its middle moving.
    public func resizeAttachedSheet(to size: AppKit.NSSize) {
        guard frame.size != size else { return }
        let old = frame
        setFrame(AppKit.NSRect(x: (old.midX - size.width / 2).rounded(), y: (old.midY - size.height / 2).rounded(),
                               width: size.width, height: size.height), display: true)
    }

    /// Centers `alert` over this window, over a dimmed backdrop that blocks the clicks outside.
    private func presentAlert(_ alert: ModalSheetWindow, animates: Bool,
                              handler: ((AppKit.NSApplication.ModalResponse) -> Void)?) {
        alert.titleVisibility = .hidden
        alert.titlebarAppearsTransparent = true
        alert.standardWindowButton(.closeButton)?.isHidden = true
        alert.standardWindowButton(.miniaturizeButton)?.isHidden = true
        alert.standardWindowButton(.zoomButton)?.isHidden = true
        alert.isMovable = false
        alert.animationBehavior = .none
        let size = alert.frame.size
        alert.setFrameOrigin(AppKit.NSPoint(x: (frame.midX - size.width / 2).rounded(),
                                            y: (frame.midY - size.height / 2).rounded()))

        let isDark = alert.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let scrim = AlertBackdropWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        scrim.isReleasedWhenClosed = false
        scrim.isOpaque = false
        scrim.backgroundColor = .clear
        scrim.hasShadow = false
        scrim.ignoresMouseEvents = false
        scrim.alertWindow = alert
        let backdrop = AppKit.NSView(frame: AppKit.NSRect(origin: .zero, size: frame.size))
        backdrop.wantsLayer = true
        backdrop.layer?.backgroundColor = AppKit.NSColor.black.withAlphaComponent(isDark ? 0.36 : 0.18).cgColor
        backdrop.layer?.cornerRadius = 10
        backdrop.layer?.masksToBounds = true
        scrim.contentView = backdrop

        let presentation = AlertPresentation()
        presentation.parent = self
        presentation.scrim = scrim
        presentation.animates = animates
        presentation.handler = handler
        ModalAlerts.presentations.setObject(presentation, forKey: alert)

        if animates {
            alert.alphaValue = 0
            scrim.alphaValue = 0
        }
        addChildWindow(alert, ordered: .above)
        alert.addChildWindow(scrim, ordered: .below)
        alert.makeKeyAndOrderFront(nil)
        if animates {
            if let frameLayer = alert.contentView?.superview?.layer ?? alert.contentView?.layer {
                let bounds = frameLayer.bounds
                let anim = CABasicAnimation(keyPath: "transform")
                anim.fromValue = Self.centeredScale(0.92, size: bounds.size)
                anim.toValue = CATransform3DIdentity
                anim.duration = 0.17
                anim.timingFunction = CAMediaTimingFunction(name: .easeOut)
                frameLayer.add(anim, forKey: "alertAppearScale")
            }
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.17
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                alert.animator().alphaValue = 1
                scrim.animator().alphaValue = 1
            }
        }
    }

    /// Takes an alert off this window, with its fade and its scale when it animates, and gives this window the focus.
    private func dismissAlert(_ alert: AppKit.NSWindow, presentation: AlertPresentation,
                              returnCode: AppKit.NSApplication.ModalResponse) {
        DispatchQueue.main.async { [weak self, weak alert] in
            guard let self, let alert else { return }
            let finish: @MainActor () -> Void = {
                if let scrim = presentation.scrim {
                    alert.removeChildWindow(scrim)
                    scrim.orderOut(nil)
                    presentation.scrim = nil
                }
                self.removeChildWindow(alert)
                self.makeKeyAndOrderFront(nil)
                presentation.handler?(returnCode)
            }
            if presentation.animates {
                presentation.scrim?.ignoresMouseEvents = true
                if let frameLayer = alert.contentView?.superview?.layer ?? alert.contentView?.layer {
                    let bounds = frameLayer.bounds
                    let anim = CABasicAnimation(keyPath: "transform")
                    anim.fromValue = CATransform3DIdentity
                    anim.toValue = Self.centeredScale(0.94, size: bounds.size)
                    anim.duration = 0.15
                    anim.timingFunction = CAMediaTimingFunction(name: .easeIn)
                    anim.fillMode = .forwards
                    anim.isRemovedOnCompletion = false
                    frameLayer.add(anim, forKey: "alertDisappearScale")
                }
                NSAnimationContext.runAnimationGroup({ context in
                    context.duration = 0.15
                    context.timingFunction = CAMediaTimingFunction(name: .easeIn)
                    alert.animator().alphaValue = 0
                    presentation.scrim?.animator().alphaValue = 0
                }, completionHandler: {
                    MainActor.assumeIsolated { finish() }
                })
            } else {
                finish()
            }
        }
    }

    /// A scale around the middle of what is shown, as the alert grows out of it or goes back into it.
    private static func centeredScale(_ s: CoreGraphics.CGFloat, size: CoreGraphics.CGSize) -> CATransform3D {
        var t = CATransform3DIdentity
        t = CATransform3DTranslate(t, size.width / 2, size.height / 2, 0)
        t = CATransform3DScale(t, s, s, 1)
        t = CATransform3DTranslate(t, -size.width / 2, -size.height / 2, 0)
        return t
    }
}
#endif
