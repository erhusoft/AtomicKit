#if os(Windows)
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
}

extension NSWindow {
    /// The sheet shown over this window, if there is one.
    public var attachedSheet: NSWindow? { WindowsSheets.sheets[ObjectIdentifier(self)] }

    /// The window this one is a sheet of.
    public var sheetParent: NSWindow? { WindowsSheets.parents[ObjectIdentifier(self)] }

    /// Whether the window is a sheet: it has no title bar, as the sheets of the Mac.
    var isSheetWindow: Bool { styleMask.contains(.docModalWindow) }

    /// Shows `sheet` hanging from the top of the content of this window, which takes no input while it is there. As on the
    /// Mac, the sheet goes with the window when it moves.
    public func beginSheet(_ sheet: NSWindow, completionHandler handler: ((NSApplication.ModalResponse) -> Void)? = nil) {
        guard attachedSheet == nil, let hwnd, let sheetHwnd = sheet.hwnd else { return }
        WindowsSheets.sheets[ObjectIdentifier(self)] = sheet
        WindowsSheets.parents[ObjectIdentifier(sheet)] = self
        if let handler { WindowsSheets.handlers[ObjectIdentifier(sheet)] = handler }
        // Owned by the window: always over it, out of the taskbar, and minimized with it.
        let exStyle = GetWindowLongPtrW(sheetHwnd, GWL_EXSTYLE) & ~LONG_PTR(WS_EX_APPWINDOW)
        SetWindowLongPtrW(sheetHwnd, GWL_EXSTYLE, exStyle)
        SetWindowLongPtrW(sheetHwnd, GWLP_HWNDPARENT, LONG_PTR(Int(bitPattern: UnsafeRawPointer(hwnd))))
        placeAttachedSheet()
        EnableWindow(hwnd, false)
        InvalidateRect(hwnd, nil, false)
        UpdateWindow(hwnd)
        sheet.makeKeyAndOrderFront(nil)
    }

    /// Takes `sheet` off this window, which takes input again, and tells whoever began it.
    public func endSheet(_ sheet: NSWindow, returnCode: NSApplication.ModalResponse = .cancel) {
        guard attachedSheet === sheet else { return }
        WindowsSheets.sheets[ObjectIdentifier(self)] = nil
        WindowsSheets.parents[ObjectIdentifier(sheet)] = nil
        let handler = WindowsSheets.handlers.removeValue(forKey: ObjectIdentifier(sheet))
        if let hwnd {
            // Before the sheet goes, so that Windows gives this window the focus and not another app.
            EnableWindow(hwnd, true)
            InvalidateRect(hwnd, nil, false)
            SetForegroundWindow(hwnd)
            SetFocus(hwnd)
        }
        sheet.orderOut(nil)
        makeKey()
        handler?(returnCode)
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
    public func setFrame(_ frame: NSRect, display flag: Bool) {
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
    public var screenFrame: NSRect {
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
}
#endif
