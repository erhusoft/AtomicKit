#if os(Windows)
import Foundation
import WinSDK
import AtomicGraphics

// The popovers of Windows as the ones of the Mac: a window of their own with no frame, where only the bubble and its
// arrow are seen. It can go past the edges of the window it comes from, it goes with it when it moves, and a transient
// one closes when the pointer is pressed anywhere else or Escape is pressed.

/// What tells of a popover that closes (`AppKit.NSPopoverDelegate`).
@MainActor public protocol NSPopoverDelegate: AnyObject {
    /// Whether a transient popover may close as the user asks.
    func popoverShouldClose(_ popover: NSPopover) -> Bool
    /// Receives notification after the popover closes.
    func popoverDidClose(_ notification: Notification)

    /// Receives notification before the popover closes.
    ///
    /// - Note: Pending in AtomicKit: The Windows popover does not dispatch this callback yet.
    func popoverWillClose(_ notification: Notification)
}

extension NSPopoverDelegate {
    public func popoverShouldClose(_ popover: NSPopover) -> Bool { true }
    public func popoverDidClose(_ notification: Notification) {}

    /// Receives notification before the popover closes.
    ///
    /// - Note: Pending in AtomicKit: Provides the default for an optional callback.
    public func popoverWillClose(_ notification: Notification) {
        AtomicKitPending.note("NSPopoverDelegate.popoverWillClose(_:)")
    }
}

extension NSPopover {
    /// Posted when a popover has closed.
    public static let didCloseNotification = Notification.Name("NSPopoverDidCloseNotification")
}

/// The sizes of the bubble, as the drawn popovers of AtomicUI have them.
enum WindowsPopoverMetrics {
    static let cornerRadius = 10.0
    static let arrowWidth = 22.0
    static let arrowHeight = 11.0
    /// Room around the bubble for its shadow.
    static let margin = 24.0
}

/// Where the bubble is in the window of a popover.
struct WindowsPopoverBubble {
    var body: NSRect
    var arrow: (base1: NSPoint, tip: NSPoint, base2: NSPoint)
}

/// The popovers being shown.
@MainActor enum WindowsPopovers {
    static var shown: [NSPopover] = []
}

extension NSPopover {
    /// The rect it is attached to, in the coordinates of the window's content: y goes down, as in Windows.
    fileprivate var anchorInWindow: NSRect? {
        guard let view = windowsView else { return nil }
        return NSRect(x: view.frame.origin.x + windowsRect.origin.x, y: view.frame.origin.y + windowsRect.origin.y,
                      width: windowsRect.size.width, height: windowsRect.size.height)
    }

    /// Shows it beside `rect` of `view`, in the view's coordinates with y going down. Edges as in a flipped view: `.maxY`
    /// is below, `.minY` above. It goes on the other side when there is no room on the screen.
    func windowsShow(relativeTo rect: NSRect, of view: NSView, preferredEdge: Edge) {
        guard view.window?.hwnd != nil else {
            isShown = false
            return
        }
        let window = windowsWindow ?? NSWindow(popoverContentRect: NSRect(x: 0, y: 0, width: contentSize.width, height: contentSize.height))
        windowsWindow = window
        window.popover = self
        window.appearance = appearance
        windowsView = view
        windowsRect = rect
        windowsEdge = preferredEdge
        windowsUpdateContent()
        // Shown already: it only follows the rect it is attached to.
        if WindowsPopovers.shown.contains(where: { $0 === self }) { return windowsPlace() }
        WindowsPopovers.shown.append(self)
        guard let hwnd = window.hwnd, let parent = view.window?.hwnd else { return }
        // Owned by the window: always over it, out of the taskbar, and minimized with it.
        SetWindowLongPtrW(hwnd, GWLP_HWNDPARENT, LONG_PTR(Int(bitPattern: UnsafeRawPointer(parent))))
        windowsPlace()
        window.makeKeyAndOrderFront(nil)
        window.setNeedsPopoverDisplay()
        InvalidateRect(parent, nil, false)
    }

    /// Puts what it shows in its window.
    func windowsUpdateContent() {
        guard let window = windowsWindow else { return }
        let content = (contentView as? NSView) ?? contentViewController?.view
        if let content, window.contentView !== content { window.contentView = content }
        window.appearance = appearance
    }

    /// Puts the window beside the rect it is attached to, with the size of what it shows.
    func windowsPlace() {
        guard let window = windowsWindow, let hwnd = window.hwnd, let parent = windowsView?.window?.hwnd, let anchorInWindow else { return }
        var corner = POINT(x: LONG(anchorInWindow.origin.x.rounded()), y: LONG(anchorInWindow.origin.y.rounded()))
        ClientToScreen(parent, &corner)
        let anchor = NSRect(x: Double(corner.x), y: Double(corner.y), width: anchorInWindow.size.width, height: anchorInWindow.size.height)
        let size = NSSize(width: contentSize.width.rounded(.up), height: contentSize.height.rounded(.up))
        let work = Self.workArea(of: parent)
        let a = WindowsPopoverMetrics.arrowHeight

        func fits(_ edge: Edge) -> Bool {
            switch edge {
            case .maxY: anchor.maxY + a + size.height <= work.maxY
            case .minY: anchor.minY - a - size.height >= work.minY
            case .maxX: anchor.maxX + a + size.width <= work.maxX
            case .minX: anchor.minX - a - size.width >= work.minX
            }
        }
        let opposite: Edge = switch windowsEdge {
        case .maxY: .minY
        case .minY: .maxY
        case .maxX: .minX
        case .minX: .maxX
        }
        let edge = fits(windowsEdge) || !fits(opposite) ? windowsEdge : opposite
        let isVertical = edge == .maxY || edge == .minY

        var body = NSRect(x: anchor.midX - size.width / 2, y: anchor.midY - size.height / 2, width: size.width, height: size.height)
        switch edge {
        case .maxY: body.origin.y = anchor.maxY + a
        case .minY: body.origin.y = anchor.minY - a - size.height
        case .maxX: body.origin.x = anchor.maxX + a
        case .minX: body.origin.x = anchor.minX - a - size.width
        }
        // Along the side of the arrow it stays on the screen.
        if isVertical {
            body.origin.x = min(max(body.origin.x, work.minX), max(work.minX, work.maxX - size.width))
        } else {
            body.origin.y = min(max(body.origin.y, work.minY), max(work.minY, work.maxY - size.height))
        }
        body.origin.x = body.origin.x.rounded()
        body.origin.y = body.origin.y.rounded()

        // The arrow points at the middle of the rect, where the rounded corners leave room for it.
        let m = WindowsPopoverMetrics.margin, r = WindowsPopoverMetrics.cornerRadius, half = WindowsPopoverMetrics.arrowWidth / 2
        let local = NSRect(x: m, y: m, width: size.width, height: size.height)
        let arrow: (base1: NSPoint, tip: NSPoint, base2: NSPoint)
        if isVertical {
            let low = local.minX + min(r + half, size.width / 2), high = local.maxX - min(r + half, size.width / 2)
            let x = min(max(anchor.midX - body.origin.x + m, low), high)
            let base = edge == .maxY ? local.minY : local.maxY, tip = edge == .maxY ? local.minY - a : local.maxY + a
            arrow = (NSPoint(x: x - half, y: base), NSPoint(x: x, y: tip), NSPoint(x: x + half, y: base))
        } else {
            let low = local.minY + min(r + half, size.height / 2), high = local.maxY - min(r + half, size.height / 2)
            let y = min(max(anchor.midY - body.origin.y + m, low), high)
            let base = edge == .maxX ? local.minX : local.maxX, tip = edge == .maxX ? local.minX - a : local.maxX + a
            arrow = (NSPoint(x: base, y: y - half), NSPoint(x: tip, y: y), NSPoint(x: base, y: y + half))
        }
        window.popoverBubble = WindowsPopoverBubble(body: local, arrow: arrow)
        let width = size.width + 2 * m, height = size.height + 2 * m
        SetWindowPos(hwnd, nil, Int32(body.origin.x - m), Int32(body.origin.y - m), Int32(width), Int32(height),
                     UINT(SWP_NOZORDER | SWP_NOACTIVATE))
        window.contentView?.frame = local
        window.contentView?.layout()
        window.setNeedsPopoverDisplay()
    }

    /// Hides it and tells the delegate.
    func windowsClose() {
        guard let index = WindowsPopovers.shown.firstIndex(where: { $0 === self }) else { return }
        WindowsPopovers.shown.remove(at: index)
        guard let window = windowsWindow else { return }
        let wasActive = window.hwnd != nil && GetActiveWindow() == window.hwnd
        let parent = windowsView?.window
        window.orderOut(nil)
        if let parent {
            // The window it came from takes the keyboard again, if the popover had it.
            if wasActive, let hwnd = parent.hwnd {
                SetForegroundWindow(hwnd)
                SetFocus(hwnd)
            }
            parent.makeKey()
            if let hwnd = parent.hwnd { InvalidateRect(hwnd, nil, false) }
        }
        delegate?.popoverDidClose(Notification(name: Self.didCloseNotification, object: self))
    }

    /// Closes it as the user asks, if it is transient and its delegate lets it.
    fileprivate func closeAsAsked() {
        guard behavior != .applicationDefined, delegate?.popoverShouldClose(self) ?? true else { return }
        performClose(nil)
    }

    /// The part of the screen windows go in, around `hwnd`.
    private static func workArea(of hwnd: HWND) -> NSRect {
        var info = MONITORINFO()
        info.cbSize = DWORD(MemoryLayout<MONITORINFO>.size)
        guard GetMonitorInfoW(MonitorFromWindow(hwnd, DWORD(MONITOR_DEFAULTTONEAREST)), &info) else {
            return NSRect(x: -100_000, y: -100_000, width: 200_000, height: 200_000)
        }
        let work = info.rcWork
        return NSRect(x: Double(work.left), y: Double(work.top), width: Double(work.right - work.left), height: Double(work.bottom - work.top))
    }
}

extension NSWindow {
    /// Closes any popovers owned by or hosted in this window when it is being closed/destroyed.
    func closeAttachedPopoversOnClose() {
        let owned = WindowsPopovers.shown.filter { $0.windowsView?.window === self || $0.windowsWindow === self }
        for popover in owned {
            popover.windowsClose()
        }
    }

    /// The popovers come with this window, where it moves.
    func placeAttachedPopovers() {
        for popover in WindowsPopovers.shown where popover.windowsView?.window === self { popover.windowsPlace() }
    }

    /// Whether `hwnd` is the window of a popover of this one: the window looks still in use while it has the keyboard.
    func hasActivePopover(_ hwnd: HWND?) -> Bool {
        guard let hwnd else { return false }
        return WindowsPopovers.shown.contains { $0.windowsWindow?.hwnd == hwnd && $0.windowsView?.window === self }
    }

    /// The pointer was pressed in this window, at `point` of its content, or out of it when there is none: the transient
    /// popovers close, but for the one attached there, so that what opened it can close it.
    func pressedForPopovers(at point: NSPoint?) {
        if let popover, let bubble = popoverBubble {
            // Pressed on its shadow, which is out of the bubble.
            if let point, !bubble.body.contains(point) { popover.closeAsAsked() }
            return
        }
        for popover in WindowsPopovers.shown {
            if let point, popover.windowsView?.window === self, popover.anchorInWindow?.contains(point) == true { continue }
            popover.closeAsAsked()
        }
    }

    /// This window is no longer the one in use, and `next` is: the transient popovers it was with close, unless `next` is
    /// the popover or the window it came from.
    func resignedForPopovers(to next: HWND?) {
        for popover in WindowsPopovers.shown {
            guard let own = popover.windowsWindow, let parent = popover.windowsView?.window, own === self || parent === self else { continue }
            if let next, next == own.hwnd || next == parent.hwnd { continue }
            // Out of the message that tells it.
            DispatchQueue.main.async { MainActor.assumeIsolated { popover.closeAsAsked() } }
        }
    }

    /// Draws the window of a popover again, once the views are done with what they change. Windows does not ask for it:
    /// a window that shows a bitmap with alpha gets no `WM_PAINT` once it has shown one.
    func setNeedsPopoverDisplay() {
        guard !isPopoverDisplayPending else { return }
        isPopoverDisplayPending = true
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.isPopoverDisplayPending = false
                self.displayPopover()
            }
        }
    }

    /// Draws the bubble and what it shows, and puts them on the screen.
    private func displayPopover() {
        guard isPopoverWindow, isVisible, let target = renderTarget else { return }
        target.beginDraw()
        target.clear(color: CGColor(red: 0, green: 0, blue: 0, alpha: 0))
        paintPopoverBubble(in: target)
        contentView?.draw(NSRect(x: 0, y: 0, width: frame.size.width, height: frame.size.height))
        _ = target.endDraw()
    }

    /// Whether `point` is on the bubble of a popover or its arrow.
    func popoverBubbleContains(_ point: NSPoint) -> Bool {
        guard let bubble = popoverBubble else { return false }
        if bubble.body.contains(point) { return true }
        let (a, b, c) = bubble.arrow
        func side(_ p: NSPoint, _ q: NSPoint) -> Double { (q.x - p.x) * (point.y - p.y) - (q.y - p.y) * (point.x - p.x) }
        let s1 = side(a, b), s2 = side(b, c), s3 = side(c, a)
        return (s1 >= 0 && s2 >= 0 && s3 >= 0) || (s1 <= 0 && s2 <= 0 && s3 <= 0)
    }

    /// The content of a popover's window goes in its bubble.
    var popoverContentFrame: NSRect? { popoverBubble?.body }

    /// What is not the bubble of a popover is see-through.
    func paintPopoverBubble(in target: any D2DRenderTargetBackend) {
        guard let bubble = popoverBubble, let target = target as? D2DNativeRenderTarget else { return }
        let dark = isDark
        let fill = dark ? 0.18 : 0.965
        target.fillBubble(bubble.body, cornerRadius: WindowsPopoverMetrics.cornerRadius, arrow: bubble.arrow,
                          fill: CGColor(red: fill, green: fill, blue: fill, alpha: 1),
                          border: dark ? CGColor(red: 1, green: 1, blue: 1, alpha: 0.18) : CGColor(red: 0, green: 0, blue: 0, alpha: 0.14),
                          borderWidth: 1, shadow: CGColor(red: 0, green: 0, blue: 0, alpha: dark ? 0.50 : 0.22),
                          shadowRadius: dark ? 16 : 14, shadowOffset: 6)
    }
}
#endif
