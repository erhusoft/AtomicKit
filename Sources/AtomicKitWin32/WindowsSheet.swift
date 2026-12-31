#if os(Windows)
import AtomicKitPortable
import Foundation
import WinSDK
import AtomicGraphics

extension NSApplication {
    /// Posted each time the app has gone over the messages of its windows, as AppKit does after each event.
    public static let didUpdateNotification = Notification.Name("NSApplicationDidUpdateNotification")
}

/// The sheets of the windows: which window each one is over, and what to do when it ends.
@MainActor private enum WindowsSheets {
    static var parents: [ObjectIdentifier: NSWindow] = [:]
    static var sheets: [ObjectIdentifier: NSWindow] = [:]
    static var handlers: [ObjectIdentifier: (NSApplication.ModalResponse) -> Void] = [:]
    static var isAlert: [ObjectIdentifier: Bool] = [:]
    static var animates: [ObjectIdentifier: Bool] = [:]
}

extension NSWindow {
    /// The sheet shown over this window, if there is one.
    public var attachedSheet: NSWindow? { WindowsSheets.sheets[ObjectIdentifier(self)] }

    /// The window this one is a sheet of.
    public var sheetParent: NSWindow? { WindowsSheets.parents[ObjectIdentifier(self)] }

    /// Whether the window is a sheet: it has no title bar, as the sheets of the Mac.
    var isSheetWindow: Bool { styleMask.contains(.docModalWindow) }

    /// Makes the window that shows a sheet or an alert over another window: able to take the keyboard, with no title
    /// bar, as the sheets of the Mac.
    public class func modalSheetWindow(contentRect: AtomicKitPortable.NSRect, isAlert: Bool) -> NSWindow {
        let window = NSWindow(contentRect: contentRect, styleMask: [.titled, .docModalWindow], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        return window
    }

    /// Gives the window the look of the dark or the light scheme of the system.
    public func setWindowAppearance(isDark: Bool) {
        appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)
    }

    /// Shows `sheet` over this window: it hangs from the top of the content of this window, which takes no input while
    /// it is there, and goes with it when it moves. An alert is centered over it, with a fade and a scale when it
    /// animates, and does not go with Escape or a click outside, for this window takes no input. If a sheet is still
    /// over the window, it goes away at once.
    public func presentSheet(_ sheet: NSWindow, isAlert: Bool = false, animates: Bool = true, onCancel: (() -> Void)? = nil,
                             completionHandler handler: ((NSApplication.ModalResponse) -> Void)? = nil) {
        if let current = attachedSheet { dismissSheetImmediately(current) }
        guard let hwnd, let sheetHwnd = sheet.hwnd else { return }
        WindowsSheets.sheets[ObjectIdentifier(self)] = sheet
        WindowsSheets.parents[ObjectIdentifier(sheet)] = self
        WindowsSheets.isAlert[ObjectIdentifier(sheet)] = isAlert
        WindowsSheets.animates[ObjectIdentifier(sheet)] = animates
        if let handler { WindowsSheets.handlers[ObjectIdentifier(sheet)] = handler }
        // Owned by the window: always over it, out of the taskbar, and minimized with it.
        let exStyle = GetWindowLongPtrW(sheetHwnd, GWL_EXSTYLE) & ~LONG_PTR(WS_EX_APPWINDOW)
        SetWindowLongPtrW(sheetHwnd, GWL_EXSTYLE, exStyle)
        SetWindowLongPtrW(sheetHwnd, GWLP_HWNDPARENT, LONG_PTR(Int(bitPattern: UnsafeRawPointer(hwnd))))
        if isAlert {
            sheet.titleVisibility = .hidden
            sheet.standardWindowButton(.closeButton)?.isHidden = true
            sheet.standardWindowButton(.miniaturizeButton)?.isHidden = true
            sheet.standardWindowButton(.zoomButton)?.isHidden = true
        }
        placeAttachedSheet()
        EnableWindow(hwnd, false)
        InvalidateRect(hwnd, nil, false)
        UpdateWindow(hwnd)
        if animates { sheet.alphaValue = 0 }
        sheet.makeKeyAndOrderFront(nil)
        if animates {
            if isAlert {
                sheet.animateIn(fadeFrom: 0, offsetY: 0, duration: 0.17)
            } else {
                sheet.animateIn(fadeFrom: 0, offsetY: 20, duration: 0.2)
            }
        }
    }

    /// Takes a sheet off this window at once, without its ending animation: when another one takes its place.
    private func dismissSheetImmediately(_ sheet: NSWindow) {
        WindowsSheets.sheets[ObjectIdentifier(self)] = nil
        WindowsSheets.parents[ObjectIdentifier(sheet)] = nil
        WindowsSheets.isAlert[ObjectIdentifier(sheet)] = nil
        WindowsSheets.animates[ObjectIdentifier(sheet)] = nil
        let handler = WindowsSheets.handlers.removeValue(forKey: ObjectIdentifier(sheet))
        sheet.orderOut(nil)
        handler?(.cancel)
    }

    /// Takes `sheet` off this window, which takes input again, and tells whoever began it. It fades away while it goes,
    /// and the alert scales down around its middle.
    public func dismissSheet(_ sheet: NSWindow, returnCode: NSApplication.ModalResponse = .cancel) {
        guard attachedSheet === sheet else { return }
        WindowsSheets.sheets[ObjectIdentifier(self)] = nil
        WindowsSheets.parents[ObjectIdentifier(sheet)] = nil
        let isAlert = WindowsSheets.isAlert.removeValue(forKey: ObjectIdentifier(sheet)) ?? false
        let animates = WindowsSheets.animates.removeValue(forKey: ObjectIdentifier(sheet)) ?? true
        let handler = WindowsSheets.handlers.removeValue(forKey: ObjectIdentifier(sheet))
        if let hwnd {
            // Before the sheet goes, so that Windows gives this window the focus and not another app.
            EnableWindow(hwnd, true)
            InvalidateRect(hwnd, nil, false)
            SetForegroundWindow(hwnd)
            SetFocus(hwnd)
        }
        if animates {
            sheet.animateOut(offsetY: isAlert ? 0 : 16, duration: 0.15) { [weak self] in
                self?.makeKey()
                handler?(returnCode)
            }
        } else {
            sheet.orderOut(nil)
            makeKey()
            handler?(returnCode)
        }
    }

    /// Puts the sheet or the alert at `size`, in the middle of the window it is over.
    public func resizeAttachedSheet(to size: AtomicKitPortable.NSSize) {
        let old = screenFrame
        guard old.size != size else { return }
        // The window it is over puts it in its middle.
        setFrame(NSRect(origin: old.origin, size: size), display: true)
    }

    /// Shows `sheet` hanging from the top of the content of this window, as `presentSheet` does without an alert.
    public func beginSheet(_ sheet: NSWindow, completionHandler handler: ((NSApplication.ModalResponse) -> Void)? = nil) {
        presentSheet(sheet, isAlert: false, animates: false, completionHandler: handler)
    }

    /// Takes `sheet` off this window, as `dismissSheet` does without an animation.
    public func endSheet(_ sheet: NSWindow, returnCode: NSApplication.ModalResponse = .cancel) {
        dismissSheet(sheet, returnCode: returnCode)
    }

    /// Puts the sheet in the middle of the window, as the Mac does.
    func placeAttachedSheet() {
        guard let sheet = attachedSheet, let hwnd, let sheetHwnd = sheet.hwnd else { return }
        var own = RECT(), shown = RECT()
        GetWindowRect(hwnd, &own)
        GetWindowRect(sheetHwnd, &shown)
        let width = shown.right - shown.left, height = shown.bottom - shown.top
        let x = own.left + (own.right - own.left - width) / 2
        let y = own.top + (own.bottom - own.top - height) / 2
        SetWindowPos(sheetHwnd, nil, x, y, 0, 0, UINT(SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE))
    }

    /// The window under a sheet is dimmed, as on the Mac.
    func paintSheetDimming(in target: any D2DRenderTargetBackend) {
        guard attachedSheet != nil, let target = target as? D2DNativeRenderTarget else { return }
        target.fillRectangle(CGRect(x: 0, y: 0, width: frame.size.width, height: frame.size.height),
                             color: CGColor(red: 0, green: 0, blue: 0, alpha: isDark ? 0.38 : 0.20))
    }

    /// Changes the frame of the window: its origin is that of the screen, with y going down as in Windows.
    public func setFrame(_ frame: AtomicKitPortable.NSRect, display flag: Bool) {
        guard let hwnd else {
            self.frame = frame
            return
        }
        SetWindowPos(hwnd, nil, Int32(frame.origin.x.rounded()), Int32(frame.origin.y.rounded()), Int32(frame.size.width.rounded()),
                     Int32(frame.size.height.rounded()), UINT(SWP_NOZORDER | SWP_NOACTIVATE))
        if attachedSheet != nil { placeAttachedSheet() }
        sheetParent?.placeAttachedSheet()
        if flag {
            InvalidateRect(hwnd, nil, false)
            UpdateWindow(hwnd)
        }
    }

    /// Where the window is on the screen, with y going down as in Windows.
    package var screenFrame: AtomicKitPortable.NSRect {
        guard let hwnd else { return frame }
        var shown = RECT()
        GetWindowRect(hwnd, &shown)
        return NSRect(x: Double(shown.left), y: Double(shown.top), width: Double(shown.right - shown.left), height: Double(shown.bottom - shown.top))
    }

    /// Cleans up sheet registries if this window closes while owning or being a sheet.
    func detachSheetsOnClose() {
        let key = ObjectIdentifier(self)
        if let sheet = WindowsSheets.sheets.removeValue(forKey: key) {
            let sheetKey = ObjectIdentifier(sheet)
            WindowsSheets.parents[sheetKey] = nil
            WindowsSheets.handlers[sheetKey] = nil
            WindowsSheets.isAlert[sheetKey] = nil
            WindowsSheets.animates[sheetKey] = nil
        }
        if let parent = WindowsSheets.parents.removeValue(forKey: key) {
            if WindowsSheets.sheets[ObjectIdentifier(parent)] === self {
                WindowsSheets.sheets[ObjectIdentifier(parent)] = nil
            }
            WindowsSheets.handlers[key] = nil
            if let parentHwnd = parent.hwnd {
                EnableWindow(parentHwnd, true)
                InvalidateRect(parentHwnd, nil, false)
            }
        }
    }

    /// Brings the window in: from `fadeFrom` transparency and `offsetY` points above its final place to full opacity,
    /// easing out without resizing the HWND (avoiding D2D reflow during the transition).
    public func animateIn(fadeFrom: AtomicGraphics.CGFloat = 0, scaleFrom: AtomicGraphics.CGFloat = 1, offsetY: AtomicGraphics.CGFloat = 0,
                          duration: TimeInterval = 0.17) {
        guard let hwnd, isVisible else { return }
        let final = screenFrame
        alphaValue = fadeFrom
        let baseX = Int32(final.origin.x.rounded())
        let baseY = final.origin.y
        WindowsWindowAnimations.run(duration: duration) { progress in
            if offsetY != 0 {
                // y goes down as in Windows: above the final place is a smaller y, and it slides down to it.
                let y = Int32((baseY - offsetY * (1 - progress)).rounded())
                SetWindowPos(hwnd, nil, baseX, y, 0, 0, UINT(SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE))
            }
            self.alphaValue = fadeFrom + (1 - fadeFrom) * progress
        } done: {
            self.alphaValue = 1
            if offsetY != 0 {
                SetWindowPos(hwnd, nil, baseX, Int32(baseY.rounded()), 0, 0, UINT(SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE))
            }
        }
    }

    /// Takes the window out: fades it away (and optionally slides up `offsetY` points) easing in; hides it when done.
    public func animateOut(scaleTo: AtomicGraphics.CGFloat = 1, offsetY: AtomicGraphics.CGFloat = 0, duration: TimeInterval = 0.15,
                           done: @escaping () -> Void = {}) {
        guard let hwnd, isVisible else {
            done()
            return
        }
        let initial = screenFrame
        let baseX = Int32(initial.origin.x.rounded())
        let baseY = initial.origin.y
        WindowsWindowAnimations.run(easeOut: false, duration: duration) { progress in
            if offsetY != 0 {
                let y = Int32((baseY - offsetY * progress).rounded())
                SetWindowPos(hwnd, nil, baseX, y, 0, 0, UINT(SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE))
            }
            self.alphaValue = 1 - progress
        } done: {
            self.orderOut(nil)
            self.alphaValue = 1
            if offsetY != 0 {
                SetWindowPos(hwnd, nil, baseX, Int32(baseY.rounded()), 0, 0, UINT(SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE))
            }
            done()
        }
    }
}

/// How an animation moves from the beginning to its end.
@MainActor enum WindowsWindowAnimationEasing {
    /// Starts slow and finishes fast: what comes in.
    case easeOut
    /// Starts fast and finishes slow: what goes away.
    case easeIn
}

/// The timed changes of the windows: driven by a native Win32 `SetTimer` on the UI thread so it never crosses
/// libdispatch worker threads or trips `MainActor.assumeIsolated`.
@MainActor enum WindowsWindowAnimations {
    private struct Entry {
        let easeOut: Bool
        let start: UInt64
        let total: UInt64
        let step: (Double) -> Void
        let done: () -> Void
    }

    private static var entries: [UINT_PTR: Entry] = [:]

    /// Runs `step` with the progress of `duration`, from 0 to 1, eased as asked, and calls `done` when it ends.
    static func run(easeOut: Bool = true, duration: TimeInterval, step: @escaping (Double) -> Void,
                    done: @escaping () -> Void) {
        let total = UInt64(max(0, duration) * 1000.0)
        if total == 0 {
            step(1)
            done()
            return
        }
        let timerID = SetTimer(nil, 0, 16, { _, _, id, _ in
            MainActor.assumeIsolated {
                WindowsWindowAnimations.tick(id)
            }
        })
        guard timerID != 0 else {
            step(1)
            done()
            return
        }
        entries[timerID] = Entry(easeOut: easeOut, start: GetTickCount64(), total: total, step: step, done: done)
    }

    private static func tick(_ id: UINT_PTR) {
        guard let entry = entries[id] else {
            KillTimer(nil, id)
            return
        }
        let elapsed = GetTickCount64() &- entry.start
        let progress = Double(elapsed) / Double(entry.total)
        if progress >= 1 {
            entries.removeValue(forKey: id)
            KillTimer(nil, id)
            entry.step(1)
            entry.done()
        } else {
            // Cubic ease: fast at one end and slow at the other.
            let eased = entry.easeOut ? 1 - (1 - progress) * (1 - progress) * (1 - progress) : progress * progress * progress
            entry.step(eased)
        }
    }
}
#endif
