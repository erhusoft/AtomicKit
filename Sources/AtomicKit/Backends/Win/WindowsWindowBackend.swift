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
            window.applyWindowLevel()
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
