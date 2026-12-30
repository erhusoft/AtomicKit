// SPDX-License-Identifier: Apache-2.0
#if os(Windows)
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

    package func present() {
        if let hwnd = window.hwnd {
            setLevel(window.level)
            SetWindowPos(hwnd, nil, 0, 0, 0, 0, UINT(SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED))
            ShowWindow(hwnd, SW_SHOW)
            SetForegroundWindow(hwnd)
            InvalidateRect(hwnd, nil, false)
            UpdateWindow(hwnd)
        }
        NotificationCenter.default.post(name: NSWindow.didChangeVisibilityNotification, object: window)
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

    package func move(to point: NSPoint) {
        guard let hwnd = window.hwnd else { return }
        MoveWindow(hwnd, Int32(point.x), Int32(point.y), Int32(window.frame.size.width), Int32(window.frame.size.height), true)
    }

    package func setContentSize(_ size: NSSize) {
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
        let insertAfter = level.rawValue >= NSWindow.Level.floating.rawValue
            ? HWND(bitPattern: -1) /* HWND_TOPMOST */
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
#endif
