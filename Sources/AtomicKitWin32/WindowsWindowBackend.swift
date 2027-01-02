// SPDX-License-Identifier: Apache-2.0
#if os(Windows)
import AtomicKitPortable
import Foundation
import AtomicGraphics
import WinSDK

/// The backend of a window on Windows: what the window asks of its HWND. The window makes it with its HWND
/// (`createNativeWindow`), so it is there exactly when the HWND is.
@MainActor
package final class Win32WindowBackend: WindowBackend {
    unowned let window: NSWindow

    package init(window: NSWindow) {
        self.window = window
    }

    package var hostsNativeWindow: Bool { true }

    package var windowNumber: Int { window.hwnd.map { Int(bitPattern: $0) } ?? 0 }

    package func present() {
        if let hwnd = window.hwnd {
            setLevel(window.level)
            SetWindowPos(hwnd, nil, 0, 0, 0, 0, UINT(SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED))
            ShowWindow(hwnd, SW_SHOW)
            SetForegroundWindow(hwnd)
            InvalidateRect(hwnd, nil, false)
            UpdateWindow(hwnd)
        }
        NotificationCenter.default.post(name: NSWindow.didChangeOcclusionStateNotification, object: window)
    }

    package func close() {
        window.detachSheetsOnClose()
        window.closeAttachedPopoversOnClose()
        if let hwnd = window.hwnd {
            let key = UInt(bitPattern: hwnd)
            if WindowsDnDRouter.shared.routes[key] != nil {
                WindowsDnDRouter.shared.unregister(hwnd: key)
            }
            WindowsUIA.shared.detach(hwnd: key)
            window.hwnd = nil
            window.renderTarget = nil
            DestroyWindow(hwnd)
        } else {
            window.renderTarget = nil
        }
    }

    package func move(to point: AtomicKitPortable.NSPoint) {
        guard let hwnd = window.hwnd else { return }
        MoveWindow(hwnd, Int32(point.x), Int32(point.y), Int32(window.frame.size.width), Int32(window.frame.size.height), true)
    }

    package func setContentSize(_ size: AtomicKitPortable.NSSize) {
        guard let hwnd = window.hwnd else { return }
        SetWindowPos(hwnd, nil, 0, 0, Int32(size.width), Int32(size.height), UINT(SWP_NOMOVE | SWP_NOZORDER))
    }

    package func miniaturize() {
        guard let hwnd = window.hwnd else { return }
        ShowWindow(hwnd, SW_MINIMIZE)
    }

    package func orderOut() {
        guard let hwnd = window.hwnd else { return }
        ShowWindow(hwnd, SW_HIDE)
    }

    package var isZoomed: Bool {
        guard let hwnd = window.hwnd else { return false }
        return IsZoomed(hwnd)
    }

    package func setLevel(_ level: NSWindow.Level) {
        guard let hwnd = window.hwnd else { return }
        // Over the others from the floating level up, and under them below the normal one, as the desktop.
        let insertAfter = level.rawValue >= NSWindow.Level.floating.rawValue ? HWND(bitPattern: -1) /* HWND_TOPMOST */
            : level.rawValue < NSWindow.Level.normal.rawValue ? HWND(bitPattern: 1) /* HWND_BOTTOM */
            : HWND(bitPattern: -2) /* HWND_NOTOPMOST */
        SetWindowPos(hwnd, insertAfter, 0, 0, 0, 0, UINT(SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE))
    }

    /// A value under 1 turns the window into a layered one, so that Windows fades it with everything it shows, and 1
    /// takes the style away again.
    package func setAlpha(_ alpha: AtomicGraphics.CGFloat) {
        guard let hwnd = window.hwnd else { return }
        let exStyle = GetWindowLongPtrW(hwnd, GWL_EXSTYLE)
        if alpha >= 1 {
            // Opaque again: the layered style would keep the window out of the DWM effects.
            SetWindowLongPtrW(hwnd, GWL_EXSTYLE, exStyle & ~LONG_PTR(WS_EX_LAYERED))
        } else {
            SetWindowLongPtrW(hwnd, GWL_EXSTYLE, exStyle | LONG_PTR(WS_EX_LAYERED))
            SetLayeredWindowAttributes(hwnd, 0, BYTE(AtomicGraphics.CGFloat(255) * alpha), UINT(LWA_ALPHA))
        }
    }

    /// The window of a popover is a bitmap that is drawn again; any other takes the dark or light frame of DWM.
    package func appearanceDidChange() {
        if window.isPopoverWindow {
            window.setNeedsPopoverDisplay()
        } else if let hwnd = window.hwnd {
            window.updateDwmDarkMode(hwnd)
            InvalidateRect(hwnd, nil, false)
        }
    }

    package func setNeedsDisplay() {
        if window.isPopoverWindow {
            window.setNeedsPopoverDisplay()
        } else if let hwnd = window.hwnd {
            InvalidateRect(hwnd, nil, false)
        }
    }

    package func zoom() {
        guard let hwnd = window.hwnd else { return }
        if IsZoomed(hwnd) {
            ShowWindow(hwnd, SW_RESTORE)
        } else {
            ShowWindow(hwnd, SW_MAXIMIZE)
        }
    }
}
/// What a window keeps on Windows: its `HWND`, what it is, and the state of its drawing and of the pointer. The window
/// holds it without knowing what it is (`NSWindow.platformState`), so it lives and dies with the window.
@MainActor
package final class Win32WindowState {
    // Read by the deinit, which may run on any thread; written only on the main actor.
    nonisolated(unsafe) var hwnd: HWND?
    var wasMiniaturized = false
    weak var popover: NSPopover?
    var popoverBubble: WindowsPopoverBubble?
    var isPopoverDisplayPending = false
    var sidebarBackdropWidth: Double = 0
    var requestedSidebarBackdropWidth: Double = 0
    var isSidebarBackdropActive = false
    var dwmBackdropApplied = false
    let painter = WindowsPainter()
    let toolbarLayout = WindowsToolbarLayout()
    var isTrackingPointer = false
    var hasMouseCapture = false
    var lastDragPaintTime: Double = 0

    init() {}

    /// The Win32 window keeps an unretained pointer to its NSWindow in `GWLP_USERDATA`. If the NSWindow goes away
    /// without `close()`, the window would outlive it with a dangling pointer, and the next message it gets (for
    /// example the activation Windows sends when another window is destroyed) would crash. Clearing the pointer first
    /// makes every later message, `WM_DESTROY` included, take the plain `DefWindowProcW` path.
    ///
    /// Not isolated: an isolated deinit reached off the main actor is only queued, and until it runs the window
    /// points at freed memory. So the pointer goes at once, on whatever thread lets go of the window. Only the thread
    /// that made the window may destroy it; from another one it is asked to close, which `DefWindowProcW` turns into
    /// `DestroyWindow` on its own thread.
    deinit {
        guard let hwnd else { return }
        SetWindowLongPtrW(hwnd, GWLP_USERDATA, 0)
        if GetWindowThreadProcessId(hwnd, nil) == GetCurrentThreadId() {
            DestroyWindow(hwnd)
        } else {
            PostMessageW(hwnd, UINT(WM_CLOSE), 0, 0)
        }
    }
}
#endif
