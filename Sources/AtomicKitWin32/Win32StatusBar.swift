// SPDX-License-Identifier: Apache-2.0
import WinSDK
import AtomicKitPortable

/// Shows status items as icons in the notification area of the taskbar.
@MainActor
final class Win32StatusBarBackend: NSStatusBarBackend {
    func makeTrayIcon(for item: NSStatusItem) -> (any NSStatusItemTrayIcon)? {
        Win32TrayIcon(item: item)
    }

    var cursorPoint: NSPoint {
        var pt = POINT()
        GetCursorPos(&pt)
        return NSPoint(x: Double(pt.x), y: Double(pt.y))
    }
}

/// One icon in the notification area: a message-only window receives its clicks and calls the item's `onAction`.
@MainActor
final class Win32TrayIcon: NSStatusItemTrayIcon {
    private struct WeakIcon { weak var icon: Win32TrayIcon? }

    private weak var item: NSStatusItem?
    private var hwnd: HWND?
    private var trayID: UINT = 0
    private static var nextTrayID: UINT = 1
    private static var icons: [HWND: WeakIcon] = [:]
    private static var classRegistered = false
    private static let className = Array("AtomicTrayMessageWindow".utf16) + [0]
    private static let callbackMessage = UINT(WM_APP + 1)

    init?(item: NSStatusItem) {
        self.item = item
        Self.registerClassIfNeeded()
        let hInstance = GetModuleHandleW(nil)
        let made = Self.className.withUnsafeBufferPointer { name in
            CreateWindowExW(0, name.baseAddress, nil, 0, 0, 0, 0, 0, HWND(bitPattern: -3) /* HWND_MESSAGE */, nil, hInstance, nil)
        }
        guard let made else { return nil }
        hwnd = made
        trayID = Self.nextTrayID
        Self.nextTrayID &+= 1
        Self.icons[made] = WeakIcon(icon: self)

        var nid = NOTIFYICONDATAW()
        nid.cbSize = DWORD(MemoryLayout<NOTIFYICONDATAW>.size)
        nid.hWnd = made
        nid.uID = trayID
        nid.uFlags = UINT(NIF_MESSAGE | NIF_ICON | NIF_TIP)
        nid.uCallbackMessage = Self.callbackMessage
        nid.hIcon = LoadIconW(nil, UnsafePointer<WCHAR>(bitPattern: 32512) /* IDI_APPLICATION */)
        Self.fillTip(&nid, with: item.title)
        Shell_NotifyIconW(DWORD(NIM_ADD), &nid)
    }

    func update(title: String) {
        guard let hwnd else { return }
        var nid = NOTIFYICONDATAW()
        nid.cbSize = DWORD(MemoryLayout<NOTIFYICONDATAW>.size)
        nid.hWnd = hwnd
        nid.uID = trayID
        nid.uFlags = UINT(NIF_TIP)
        Self.fillTip(&nid, with: title)
        Shell_NotifyIconW(DWORD(NIM_MODIFY), &nid)
    }

    func remove() {
        guard let hwnd else { return }
        var nid = NOTIFYICONDATAW()
        nid.cbSize = DWORD(MemoryLayout<NOTIFYICONDATAW>.size)
        nid.hWnd = hwnd
        nid.uID = trayID
        Shell_NotifyIconW(DWORD(NIM_DELETE), &nid)
        Self.icons[hwnd] = nil
        self.hwnd = nil
        DestroyWindow(hwnd)
    }

    private static func registerClassIfNeeded() {
        guard !classRegistered else { return }
        classRegistered = true
        className.withUnsafeBufferPointer { name in
            var wc = WNDCLASSEXW()
            wc.cbSize = UINT(MemoryLayout<WNDCLASSEXW>.size)
            wc.lpfnWndProc = { hwnd, msg, wParam, lParam in
                if msg == Win32TrayIcon.callbackMessage, let hwnd {
                    let event = UInt32(lParam & 0xFFFF)
                    if event == UInt32(WM_LBUTTONUP) || event == UInt32(WM_RBUTTONUP) {
                        MainActor.assumeIsolated { Win32TrayIcon.icons[hwnd]?.icon?.item?.onAction?() }
                    }
                    return 0
                }
                return DefWindowProcW(hwnd, msg, wParam, lParam)
            }
            wc.hInstance = GetModuleHandleW(nil)
            wc.lpszClassName = name.baseAddress
            RegisterClassExW(&wc)
        }
    }

    private static func fillTip(_ nid: inout NOTIFYICONDATAW, with text: String) {
        let units = Array(text.utf16.prefix(127)) + [0]
        withUnsafeMutableBytes(of: &nid.szTip) { raw in
            let dst = raw.bindMemory(to: WCHAR.self)
            for (i, u) in units.enumerated() where i < dst.count { dst[i] = u }
        }
    }
}
