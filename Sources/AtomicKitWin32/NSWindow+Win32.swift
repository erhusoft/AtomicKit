// SPDX-License-Identifier: Apache-2.0
// The Win32 half of NSWindow: what it does with its HWND, its window procedure and how it makes the window.
// Its state is in Win32WindowState; the portable window reaches it through Win32WindowPlatform and Win32WindowBackend.
#if canImport(WinSDK)
import AtomicKitPortable
import Foundation
import AtomicGraphics
import CAtomicKitWin
import WinSDK

extension NSWindow {

    /// Whether Windows shows the window minimized (`isMiniaturized`).
    var isIconic: Bool { hwnd.map { IsIconic($0) } ?? false }

    private var terminationState: WindowTerminationState {
        let auxiliary = self is NSPanel || isPopoverWindow || isNonActivatingPanel
            || sheetParent != nil || styleMask.contains(.utilityWindow)
        return WindowTerminationState(kind: auxiliary ? .auxiliary : .document,
                                      isVisible: isVisible, isMiniaturized: isMiniaturized)
    }

    /// Full monitor bounds and work area (excluding taskbar) in top-left screen coordinates.
    package var screenMetrics: (bounds: AtomicKitPortable.NSRect, visible: AtomicKitPortable.NSRect) {
        var info = MONITORINFO()
        info.cbSize = DWORD(MemoryLayout<MONITORINFO>.size)
        let monitor = hwnd.map { MonitorFromWindow($0, DWORD(MONITOR_DEFAULTTONEAREST)) }
            ?? MonitorFromPoint(POINT(x: 0, y: 0), DWORD(MONITOR_DEFAULTTOPRIMARY))
        guard GetMonitorInfoW(monitor, &info) else {
            return (NSRect(x: 0, y: 0, width: 1920, height: 1080), NSRect(x: 0, y: 0, width: 1920, height: 1040))
        }
        let m = info.rcMonitor, w = info.rcWork
        return (
            NSRect(x: Double(m.left), y: Double(m.top), width: Double(m.right - m.left), height: Double(m.bottom - m.top)),
            NSRect(x: Double(w.left), y: Double(w.top), width: Double(w.right - w.left), height: Double(w.bottom - w.top))
        )
    }

    /// Whether the window can be made full size with its button: it can be resized and does not say no to full screen.
    var canZoom: Bool { styleMask.contains(.resizable) && !collectionBehavior.contains(.fullScreenNone) }

    /// Gives the window of the system the buttons and the border of the style mask, for what changed from `old`, and
    /// lays the content out again when it goes under the title bar or stops doing so.
    func applyStyle(from old: NSWindowStyleMask) {
        let changed = old.symmetricDifference(styleMask)
        if changed.contains(.fullSizeContentView) { placeContent() }
        guard let hwnd, !isPopoverWindow, !isNonActivatingPanel else { return }
        var style = GetWindowLongPtrW(hwnd, GWL_STYLE)
        func set(_ flag: Int32, _ on: Bool) { if on { style |= LONG_PTR(flag) } else { style &= ~LONG_PTR(flag) } }
        if changed.contains(.miniaturizable) { set(WS_MINIMIZEBOX, styleMask.contains(.miniaturizable)) }
        if changed.contains(.resizable) { set(WS_THICKFRAME, styleMask.contains(.resizable)) }
        set(WS_MAXIMIZEBOX, canZoom)
        SetWindowLongPtrW(hwnd, GWL_STYLE, style)
        InvalidateRect(hwnd, nil, false)
    }

    /// Shows the window owned by `parent`, over it: a panel that does not activate leaves the keyboard where it is.
    func orderFront(ownedBy parent: NSWindow) {
        ensureNativeWindow()
        self.isVisible = true
        guard let hwnd else { return }
        if let parentHwnd = parent.hwnd {
            SetWindowLongPtrW(hwnd, GWLP_HWNDPARENT, LONG_PTR(Int(bitPattern: UnsafeRawPointer(parentHwnd))))
        }
        ShowWindow(hwnd, isNonActivatingPanel ? SW_SHOWNOACTIVATE : SW_SHOW)
        InvalidateRect(hwnd, nil, false)
        UpdateWindow(hwnd)
    }

    /// Makes the window of the system if there is none yet: one that was asked for deferred is made when it is
    /// shown, as on the Mac.
    func ensureNativeWindow() {
        guard hwnd == nil, usesNativeSurface else { return }
        createNativeWindow()
    }

    #if os(Windows)
    /// Whether this is the window that stands for the app, as the main window of AppKit is
    /// (`AppKit.NSWindow.isMainWindow`): not a popover, a panel or a sheet.
    var standsForApp: Bool {
        guard !isPopoverWindow, !isNonActivatingPanel, sheetParent == nil else { return false }
        if let key = NSApp.keyWindow { return key === self }
        return NSApp.windows.first === self
    }
    #endif

    func updateDwmDarkMode(_ hwnd: HWND) {
        var dark: DWORD = isDark ? 1 : 0
        DwmSetWindowAttribute(hwnd, 20, &dark, DWORD(MemoryLayout<DWORD>.size))
    }

    /// Enables or updates the translucent Windows 11 DWM Acrylic backdrop behind the sidebar strip.
    package func setSidebarBackdropWidth(_ width: Double) {
        requestedSidebarBackdropWidth = max(0, width)
        let clamped = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency ? 0 : requestedSidebarBackdropWidth
        let wantsBackdrop = clamped > 0
        guard abs(clamped - sidebarBackdropWidth) > 0.5 || wantsBackdrop != dwmBackdropApplied else { return }
        sidebarBackdropWidth = clamped
        guard let hwnd, !isPopoverWindow, !isNonActivatingPanel, !isSheetWindow else {
            isSidebarBackdropActive = false
            return
        }
        if wantsBackdrop, !dwmBackdropApplied {
            var margins = MARGINS(cxLeftWidth: -1, cxRightWidth: -1, cyTopHeight: -1, cyBottomHeight: -1)
            DwmExtendFrameIntoClientArea(hwnd, &margins)
            // 3 = DWMSBT_TRANSIENTWINDOW (Acrylic: real translucent behind-window blur matching macOS sidebar).
            var backdrop: DWORD = 3
            let hr = DwmSetWindowAttribute(hwnd, 38, &backdrop, DWORD(MemoryLayout<DWORD>.size))
            dwmBackdropApplied = true
            isSidebarBackdropActive = (hr == 0)
            setSystemMenuAllowed(false)
        } else if !wantsBackdrop, dwmBackdropApplied {
            var backdrop: DWORD = 1 // DWMSBT_NONE
            DwmSetWindowAttribute(hwnd, 38, &backdrop, DWORD(MemoryLayout<DWORD>.size))
            var margins = MARGINS(cxLeftWidth: 1, cxRightWidth: 1, cyTopHeight: 1, cyBottomHeight: 1)
            DwmExtendFrameIntoClientArea(hwnd, &margins)
            dwmBackdropApplied = false
            isSidebarBackdropActive = false
            setSystemMenuAllowed(false)
        }
        InvalidateRect(hwnd, nil, false)
    }

    /// Windows paints the buttons of its own title bar over any window with `WS_SYSMENU` that carries a system
    /// backdrop, even where the client area covers the whole window. This window paints the semaphores of its own,
    /// so the flag of the system menu goes away while a backdrop shines and comes back when it is over.
    private func setSystemMenuAllowed(_ allowed: Bool) {
        guard let hwnd else { return }
        let style = GetWindowLongPtrW(hwnd, GWL_STYLE)
        let masked = allowed ? style | LONG_PTR(WS_SYSMENU) : style & ~LONG_PTR(WS_SYSMENU)
        guard masked != style else { return }
        SetWindowLongPtrW(hwnd, GWL_STYLE, masked)
        SetWindowPos(hwnd, nil, 0, 0, 0, 0,
                     UINT(SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE))
    }
    /// How wide the strip at the leading edge is that shows what is behind the window: as far as the visual effect views
    /// that blend with what is behind it go, among those that start at that edge.
    var behindWindowStripWidth: Double {
        func widest(in view: NSView) -> Double {
            var found = 0.0
            if !view.isHidden {
                if let effect = view as? NSVisualEffectView, effect.blendingMode == .behindWindow {
                    let place = effect.frameInWindow
                    if place.minX <= 0.5, place.width > 0, place.height > 0 { found = place.maxX }
                }
                for subview in view.subviews { found = max(found, widest(in: subview)) }
            }
            return found
        }
        return contentView.map(widest) ?? 0
    }

    /// The current pointer position in the window's client coordinates (top-left origin on Windows).
    var pointerLocation: AtomicKitPortable.NSPoint {
        var pt = POINT()
        guard GetCursorPos(&pt), let hwnd else { return .zero }
        ScreenToClient(hwnd, &pt)
        return NSPoint(x: Double(pt.x), y: Double(pt.y))
    }
    func placeContent() {
        let top = reservedTopHeight
        contentView?.frame = popoverContentFrame ?? NSRect(x: 0, y: top, width: frame.size.width, height: max(0, frame.size.height - top))
        if let hwnd { InvalidateRect(hwnd, nil, false) }
    }
    /// Whether it is the window that is being used.
    var isActive: Bool {
        guard let hwnd else { return false }
        let active = GetActiveWindow()
        // A popover of it takes the keyboard, as on the Mac, and it still looks in use.
        return active == hwnd || hasActivePopover(active)
    }

    /// Whether the window has a title bar. On Windows it is always the one drawn here: the one of the system never shows.
    /// A sheet has none, as on the Mac.
    var hasOwnTitlebar: Bool {
        (styleMask.contains(.titled) || styleMask.contains(.fullSizeContentView)) && !isSheetWindow
    }

    @MainActor private static var isClassRegistered: Bool = false

    @MainActor
    private static func registerWindowClassIfNeeded(hInstance: HINSTANCE?) {
        guard !isClassRegistered else { return }
        let className = "SAGCustomChromeWindowHostClass"
        className.withCString(encodedAs: UTF16.self) { classPtr in
            var wc = WNDCLASSEXW()
            wc.cbSize = UINT(MemoryLayout<WNDCLASSEXW>.size)
            wc.style = UINT(CS_HREDRAW | CS_VREDRAW | CS_DBLCLKS)
            wc.lpfnWndProc = { (hwnd, uMsg, wParam, lParam) -> LRESULT in
                return NSWindow.handleWin32Message(hwnd: hwnd, uMsg: uMsg, wParam: wParam, lParam: lParam)
            }
            wc.hInstance = hInstance
            wc.hCursor = LoadCursorW(nil, UnsafePointer<WCHAR>(bitPattern: 32512)) // IDC_ARROW
            wc.lpszClassName = classPtr
            _ = RegisterClassExW(&wc)
        }
        isClassRegistered = true
    }

    private static func handleWin32Message(hwnd: HWND?, uMsg: UINT, wParam: WPARAM, lParam: LPARAM) -> LRESULT {
        guard let hwnd else { return DefWindowProcW(nil, uMsg, wParam, lParam) }
        
        let ptr = GetWindowLongPtrW(hwnd, GWLP_USERDATA)
        guard ptr != 0 else {
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)
        }
        let window = Unmanaged<NSWindow>.fromOpaque(UnsafeRawPointer(bitPattern: Int(ptr))!).takeUnretainedValue()

        switch uMsg {
        #if canImport(WinSDK)
        case UINT(WM_GETMINMAXINFO):
            let pMMI = UnsafeMutablePointer<MINMAXINFO>(bitPattern: Int(lParam))
            if let pMMI {
                if window.minSize.width > 0 { pMMI.pointee.ptMinTrackSize.x = LONG(window.minSize.width.rounded(.up)) }
                if window.minSize.height > 0 { pMMI.pointee.ptMinTrackSize.y = LONG(window.minSize.height.rounded(.up)) }
                if window.maxSize.width.isFinite, window.maxSize.width < 100_000 {
                    pMMI.pointee.ptMaxTrackSize.x = LONG(window.maxSize.width.rounded(.up))
                }
                if window.maxSize.height.isFinite, window.maxSize.height < 100_000 {
                    pMMI.pointee.ptMaxTrackSize.y = LONG(window.maxSize.height.rounded(.up))
                }
                let hMonitor = MonitorFromWindow(hwnd, DWORD(MONITOR_DEFAULTTONEAREST))
                var mi = MONITORINFO()
                mi.cbSize = DWORD(MemoryLayout<MONITORINFO>.size)
                if GetMonitorInfoW(hMonitor, &mi) {
                    pMMI.pointee.ptMaxPosition.x = mi.rcWork.left - mi.rcMonitor.left
                    pMMI.pointee.ptMaxPosition.y = mi.rcWork.top - mi.rcMonitor.top
                    pMMI.pointee.ptMaxSize.x = mi.rcWork.right - mi.rcWork.left
                    pMMI.pointee.ptMaxSize.y = mi.rcWork.bottom - mi.rcWork.top
                    return 0
                }
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)
        #endif

        case UINT(WM_MOUSEACTIVATE) where window.isNonActivatingPanel:
            return LRESULT(MA_NOACTIVATE)

        case UINT(WM_ERASEBKGND):
            // Returning 1 informs Windows that the background is completely handled by our Direct2D engine
            return 1

        case UINT(WM_NCCALCSIZE):
            // Returning 0 removes the native title bar completely while keeping Aero Snap and shadows. It is so for every
            // style: the title bar of Windows is never shown.
            return 0

        case UINT(WM_NCACTIVATE):
            // With -1 the system does not paint its title bar again when the window gains or loses the focus.
            return DefWindowProcW(hwnd, uMsg, wParam, -1)

        case UINT(WM_NCLBUTTONDOWN), UINT(WM_NCRBUTTONDOWN):
            // Pressed on the title bar or the edges.
            window.pressedForPopovers(at: nil)
            if uMsg == UINT(WM_NCLBUTTONDOWN) && wParam == WPARAM(HTMAXBUTTON) {
                return 0
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_NCLBUTTONUP):
            if wParam == WPARAM(HTMAXBUTTON) {
                if window.styleMask.contains(.resizable) { window.zoom(nil) }
                return 0
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_NCMOUSEMOVE):
            let isMaxHover = window.hasOwnTitlebar && wParam == WPARAM(HTMAXBUTTON)
            if window.isTrafficLightHovered != isMaxHover {
                window.isTrafficLightHovered = isMaxHover
                InvalidateRect(hwnd, nil, false)
            }
            if isMaxHover {
                var track = TRACKMOUSEEVENT()
                track.cbSize = DWORD(MemoryLayout<TRACKMOUSEEVENT>.size)
                track.dwFlags = DWORD(TME_LEAVE | TME_NONCLIENT)
                track.hwndTrack = hwnd
                _ = TrackMouseEvent(&track)
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_NCMOUSELEAVE):
            if window.isTrafficLightHovered {
                window.isTrafficLightHovered = false
                InvalidateRect(hwnd, nil, false)
            }
            return 0

        case UINT(WM_NCRBUTTONUP) where wParam == WPARAM(HTCAPTION):
            // The title bar does not open the window menu of Windows.
            return 0

        case UINT(WM_SYSCOMMAND) where (wParam & 0xFFF0) == 0xF100 /* SC_KEYMENU */:
            // Neither does Alt+Space. Alt+F4 comes as another command and still closes the window.
            return 0

        case UINT(WM_NCHITTEST) where window.isPopoverWindow:
            // Out of the bubble the pointer goes to the window behind, as over the shadow of a popover on the Mac.
            var point = POINT(x: LONG(Int16(truncatingIfNeeded: lParam & 0xFFFF)), y: LONG(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF)))
            ScreenToClient(hwnd, &point)
            return window.popoverBubbleContains(NSPoint(x: Double(point.x), y: Double(point.y))) ? LRESULT(HTCLIENT) : LRESULT(HTTRANSPARENT)

        case UINT(WM_NCHITTEST):
            if window.hasOwnTitlebar || window.styleMask.contains(.resizable) {
                let screenX = Int32(Int16(truncatingIfNeeded: lParam & 0xFFFF))
                let screenY = Int32(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF))
                #if canImport(WinSDK)
                var pt = POINT(x: screenX, y: screenY)
                ScreenToClient(hwnd, &pt)
                let clientPoint = NSPoint(x: Double(pt.x), y: Double(pt.y))
                #else
                let clientPoint = NSPoint(x: Double(screenX) - window.frame.origin.x, y: Double(screenY) - window.frame.origin.y)
                #endif

                // Expose the green zoom button as HTMAXBUTTON so Windows 11 shows its native Snap Layouts flyout.
                let tlX = window.trafficLightX
                let tlTop = window.trafficLightY - 0.5
                if window.hasOwnTitlebar && window.styleMask.contains(.resizable)
                    && !window.isStandardButtonHidden(.zoomButton)
                    && clientPoint.y >= tlTop && clientPoint.y <= tlTop + 14.0
                    && clientPoint.x >= tlX + 40.0 && clientPoint.x <= tlX + 54.0 {
                    return LRESULT(HTMAXBUTTON)
                }
                if window.hasOwnTitlebar && clientPoint.y <= window.trafficLightStripHeight && clientPoint.x <= tlX + 60.0 {
                    return LRESULT(HTCLIENT)
                }

                // The items of the toolbar take the clicks; the rest of the bar moves the window, as the title bar does.
                if window.toolbarView(at: clientPoint) != nil { return LRESULT(HTCLIENT) }
                let hit = window.hitTest(clientPoint: clientPoint)
                if hit == .client, window.isToolbarBackground(clientPoint) { return LRESULT(HTCAPTION) }
                switch hit {
                case .caption: return LRESULT(window.hasOwnTitlebar ? HTCAPTION : HTCLIENT)
                case .closeButton: return LRESULT(HTCLIENT)
                case .minButton: return LRESULT(HTCLIENT)
                case .maxButton: return LRESULT(HTCLIENT)
                case .left: return LRESULT(HTLEFT)
                case .right: return LRESULT(HTRIGHT)
                case .top: return LRESULT(HTTOP)
                case .bottom: return LRESULT(HTBOTTOM)
                case .topLeft: return LRESULT(HTTOPLEFT)
                case .topRight: return LRESULT(HTTOPRIGHT)
                case .bottomLeft: return LRESULT(HTBOTTOMLEFT)
                case .bottomRight: return LRESULT(HTBOTTOMRIGHT)
                case .client: return LRESULT(HTCLIENT)
                }
            }
            return LRESULT(HTCLIENT)

        case UINT(WM_NCLBUTTONDBLCLK):
            if wParam == WPARAM(HTCAPTION) {
                window.zoom(nil)
                return 0
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_LBUTTONDBLCLK):
            let x = Double(Int16(truncatingIfNeeded: lParam & 0xFFFF))
            let y = Double(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF))
            // Si el doble click es en la barra de título (pero fuera de los semáforos), alternar zoom/maximizar
            let inTrafficLights = y <= window.trafficLightStripHeight && x <= window.trafficLightX + 60.0
            if window.hasOwnTitlebar && y <= window.effectiveToolbarHeight && !inTrafficLights && window.toolbarView(at: NSPoint(x: x, y: y)) == nil {
                window.zoom(nil)
                return 0
            }
            SetCapture(hwnd)
            window.hasMouseCapture = true
            window.sendEvent(NSEvent(type: .leftMouseDown, location: NSPoint(x: x, y: y), modifierFlags: WindowsEventLoop.modifiers, timestamp: WindowsEventLoop.time, clickCount: 2))
            return 0

        case UINT(WM_LBUTTONDOWN):

            let x = Double(Int16(truncatingIfNeeded: lParam & 0xFFFF))
            let y = Double(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF))

            // Check if clicking on macOS traffic light buttons (Diameter: 14)
            let tlX = window.trafficLightX
            let tlTop = window.trafficLightY - 0.5
            if window.hasOwnTitlebar && y >= tlTop && y <= tlTop + 14.0 {
                if x >= tlX && x <= tlX + 14.0 && !window.isStandardButtonHidden(.closeButton) {
                    if window.styleMask.contains(.closable) { window.close() }
                    return 0
                } else if x >= tlX + 20.0 && x <= tlX + 34.0 && !window.isStandardButtonHidden(.miniaturizeButton) {
                    if window.styleMask.contains(.miniaturizable) { window.miniaturize(nil) }
                    return 0
                } else if x >= tlX + 40.0 && x <= tlX + 54.0 && !window.isStandardButtonHidden(.zoomButton) {
                    if window.styleMask.contains(.resizable) { window.zoom(nil) }
                    return 0
                }
            }

            window.pressedForPopovers(at: NSPoint(x: x, y: y))
            if window.isPopoverWindow, window.popoverBubble?.body.contains(NSPoint(x: x, y: y)) != true { return 0 }

            // What is dragged out of the window is still followed.
            SetCapture(hwnd)
            window.hasMouseCapture = true
            window.sendEvent(NSEvent(type: .leftMouseDown, location: NSPoint(x: x, y: y), modifierFlags: WindowsEventLoop.modifiers, timestamp: WindowsEventLoop.time))
            return 0

        case UINT(WM_RBUTTONDOWN):
            let x = Double(Int16(truncatingIfNeeded: lParam & 0xFFFF))
            let y = Double(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF))
            window.pressedForPopovers(at: NSPoint(x: x, y: y))
            window.sendEvent(NSEvent(type: .rightMouseDown, location: NSPoint(x: x, y: y), modifierFlags: WindowsEventLoop.modifiers, timestamp: WindowsEventLoop.time))
            return 0

        case UINT(WM_MOUSELEAVE):
            window.isTrackingPointer = false
            if window.isTrafficLightHovered {
                window.isTrafficLightHovered = false
                InvalidateRect(hwnd, nil, false)
            }
            window.sendEvent(NSEvent(type: .mouseExited, location: .zero, timestamp: WindowsEventLoop.time))
            return 0

        case UINT(WM_SETCURSOR) where (lParam & 0xFFFF) == LPARAM(HTCLIENT):
            // The views choose it as the pointer moves.
            return 1

        case UINT(0x003D) /* WM_GETOBJECT */:
            // UI Automation asks for the provider of the window, if there is one.
            if Win32Accessibility.trees[UInt(bitPattern: hwnd)] != nil {
                let result = atkwin_uia_getobject(UnsafeMutableRawPointer(hwnd), Int64(wParam), Int64(lParam))
                if result != 0 { return LRESULT(truncatingIfNeeded: result) }
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(0x81A1) /* ATKWIN_UIA_INVOKE */:
            // UIA invoked the button with the id in wParam: the views run what it does.
            Win32Accessibility.press(hwnd: UInt(bitPattern: hwnd), id: Int(clamping: Int64(bitPattern: wParam)))
            return 0

        case UINT(WM_ACTIVATEAPP):
            // The app as a whole: once for each of its windows, so it is told only when it changes.
            let active = wParam != 0
            if NSApplication.shared.isActive != active {
                NSApplication.shared.isActive = active
                NotificationCenter.default.post(name: active ? NSApplication.didBecomeActiveNotification
                                                    : NSApplication.didResignActiveNotification,
                                                object: NSApplication.shared)
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_ACTIVATE):
            if wParam & 0xFFFF == WPARAM(WA_INACTIVE) {
                if window.isKeyWindow {
                    window.isKeyWindow = false
                    let resigned = Notification(name: NSWindow.didResignKeyNotification, object: window)
                    window.pendingDelegate?.windowDidResignKey(resigned)
                    NotificationCenter.default.post(resigned)
                }
                window.resignedForPopovers(to: HWND(bitPattern: Int(lParam)))
            } else if window.isVisible, window.usesNativeSurface,
                      !window.isNonActivatingPanel, !window.isPopoverWindow {
                window.makeKey()
            }
            InvalidateRect(hwnd, nil, false)
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_SETTINGCHANGE):
            let appearanceChanged = WindowsAppearance.update()
            let hadBackdrop = window.isSidebarBackdropActive
            window.setSidebarBackdropWidth(window.requestedSidebarBackdropWidth)
            let backdropChanged = window.isSidebarBackdropActive != hadBackdrop
            if appearanceChanged || backdropChanged {
                window.updateDwmDarkMode(hwnd)
                window.contentView?.viewDidChangeEffectiveAppearance()
                window.toolbarAppearanceDidChange()
                InvalidateRect(hwnd, nil, false)
            }
            return 0

        case UINT(WM_TIMER):
            // Moving the window runs a loop of the system, where the animations go on.
            WindowsEventLoop.runPending()
            return 0

        case UINT(WM_LBUTTONUP):

            let x = Double(Int16(truncatingIfNeeded: lParam & 0xFFFF))
            let y = Double(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF))
            window.hasMouseCapture = false
            ReleaseCapture()
            let event = NSEvent(type: .leftMouseUp, location: NSPoint(x: x, y: y), modifierFlags: WindowsEventLoop.modifiers, timestamp: WindowsEventLoop.time)
            window.sendEvent(event)
            return 0

        case UINT(WM_CAPTURECHANGED):
            if window.hasMouseCapture {
                window.hasMouseCapture = false
                let event = NSEvent(type: .leftMouseUp, location: NSPoint(x: -1, y: -1), modifierFlags: WindowsEventLoop.modifiers, timestamp: WindowsEventLoop.time)
                window.sendEvent(event)
            }
            return 0

        case UINT(WM_MOUSEMOVE):
            let x = Double(Int16(truncatingIfNeeded: lParam & 0xFFFF))
            let y = Double(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF))

            // Check traffic light hover area
            let tlX = window.trafficLightX
            let wasHovered = window.isTrafficLightHovered
            let isHovered = window.hasOwnTitlebar && (y <= window.trafficLightStripHeight && x <= tlX + 60.0 && x >= tlX - 4.0)
            if wasHovered != isHovered {
                window.isTrafficLightHovered = isHovered
                #if canImport(WinSDK)
                InvalidateRect(hwnd, nil, false)
                #endif
            }

            if !window.isTrackingPointer {
                var track = TRACKMOUSEEVENT()
                track.cbSize = DWORD(MemoryLayout<TRACKMOUSEEVENT>.size)
                track.dwFlags = DWORD(TME_LEAVE)
                track.hwndTrack = hwnd
                window.isTrackingPointer = TrackMouseEvent(&track)
            }
            let isDragging = (wParam & WPARAM(MK_LBUTTON)) != 0
            let event = NSEvent(
                type: isDragging ? .leftMouseDragged : .mouseMoved,
                location: NSPoint(x: x, y: y),
                modifierFlags: WindowsEventLoop.modifiers,
                timestamp: WindowsEventLoop.time
            )
            window.sendEvent(event)
            if isDragging {
                let now = WindowsEventLoop.time
                if now - window.lastDragPaintTime >= 0.008 {
                    window.lastDragPaintTime = now
                    UpdateWindow(hwnd)
                }
            }
            return 0

        case UINT(WM_MOUSEWHEEL), UINT(WM_MOUSEHWHEEL):
            var delta = Double(Int16(truncatingIfNeeded: (wParam >> 16) & 0xFFFF)) / 120.0
            // The notches that came while the last frame was made go together in the next one.
            var next = MSG()
            while PeekMessageW(&next, hwnd, uMsg, uMsg, UINT(PM_REMOVE)) { delta += Double(Int16(truncatingIfNeeded: (next.wParam >> 16) & 0xFFFF)) / 120.0 }
            // It is told in the coordinates of the screen.
            var point = POINT(x: LONG(Int16(truncatingIfNeeded: lParam & 0xFFFF)), y: LONG(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF)))
            ScreenToClient(hwnd, &point)
            let modifiers = WindowsEventLoop.modifiers, isAcross = uMsg == UINT(WM_MOUSEHWHEEL)
            window.sendEvent(NSEvent(
                type: .scrollWheel,
                location: NSPoint(x: Double(point.x), y: Double(point.y)),
                modifierFlags: modifiers,
                timestamp: WindowsEventLoop.time,
                deltaX: isAcross ? -delta : modifiers.contains(.shift) ? delta : 0,
                deltaY: isAcross || modifiers.contains(.shift) ? 0 : delta
            ))
            UpdateWindow(hwnd)
            return 0

        case UINT(WM_KEYDOWN) where wParam == WPARAM(VK_ESCAPE) && window.popover != nil:
            // Escape closes a popover, as on the Mac.
            window.popover?.performClose(nil)
            return 0

        case UINT(0x010D) /* WM_IME_STARTCOMPOSITION */, UINT(0x010E) /* WM_IME_ENDCOMPOSITION */, UINT(0x010F) /* WM_IME_COMPOSITION */:
            // The IME manages its own window of composition, and the text that commits arrives as WM_CHAR: the
            // messages go their way, with the keyboard where it is.
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_KEYDOWN), UINT(WM_SYSKEYDOWN):
            if lParam & (1 << 30) == 0 { WindowsKeys.modifierChanged(wParam) }
            // The characters it types are already waiting: they come together with the key.
            var typed: [UInt16] = [], next = MSG()
            let characters = uMsg == UINT(WM_KEYDOWN) ? UINT(WM_CHAR) : UINT(WM_SYSCHAR)
            while PeekMessageW(&next, hwnd, characters, characters, UINT(PM_REMOVE)) { typed.append(UInt16(truncatingIfNeeded: next.wParam)) }
            // The key comes as on the Mac: its number there, and the characters AppKit gives it.
            let event = NSEvent(type: .keyDown, location: .zero, modifierFlags: WindowsEventLoop.modifiers, timestamp: WindowsEventLoop.time,
                                characters: WindowsKeys.typed(wParam, lParam, typed),
                                charactersIgnoringModifiers: WindowsKeys.ignoringModifiers(wParam, lParam), keyCode: WindowsKeys.code(wParam))
            event.isARepeat = lParam & (1 << 30) != 0
            window.sendEvent(event)
            // Alt+F4 and the like are of the system.
            return uMsg == UINT(WM_SYSKEYDOWN) ? DefWindowProcW(hwnd, uMsg, wParam, lParam) : 0

        case UINT(WM_CHAR):
            // What an input method typed.
            window.sendEvent(NSEvent(type: .keyDown, location: .zero, timestamp: WindowsEventLoop.time,
                                     characters: String(decoding: [UInt16(truncatingIfNeeded: wParam)], as: UTF16.self)))
            return 0

        case UINT(WM_SYSKEYUP):
            WindowsKeys.modifierChanged(wParam)
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_KEYUP):
            WindowsKeys.modifierChanged(wParam)
            let characters = WindowsKeys.ignoringModifiers(wParam, lParam)
            window.sendEvent(NSEvent(type: .keyUp, location: .zero, modifierFlags: WindowsEventLoop.modifiers, timestamp: WindowsEventLoop.time,
                                     characters: characters, keyCode: WindowsKeys.code(wParam)))
            return 0

        case UINT(WM_SIZE):
            let newWidth = Double(lParam & 0xFFFF)
            let newHeight = Double((lParam >> 16) & 0xFFFF)
            // If window is minimized (wParam == SIZE_MINIMIZED, or size is 0), do not resize render target to 0
            if wParam == 1 /* SIZE_MINIMIZED */ || newWidth <= 0 || newHeight <= 0 {
                if wParam == 1, !window.wasMiniaturized {
                    window.wasMiniaturized = true
                    NotificationCenter.default.post(name: NSWindow.didMiniaturizeNotification, object: window)
                }
                return 0
            }
            if window.wasMiniaturized {
                window.wasMiniaturized = false
                NotificationCenter.default.post(name: NSWindow.didDeminiaturizeNotification, object: window)
            }
            window.frame = NSRect(x: window.frame.origin.x, y: window.frame.origin.y, width: newWidth, height: newHeight)
            let titlebarOffset: Double = window.reservedTopHeight
            let contentHeight = max(0.0, newHeight - titlebarOffset)
            window.contentView?.frame = window.popoverContentFrame ?? NSRect(x: 0, y: titlebarOffset, width: newWidth, height: contentHeight)
            window.contentView?.layout()
            #if canImport(WinSDK)
            if window.isPopoverWindow {
                window.renderTarget?.resize(size: NSSize(width: newWidth, height: newHeight))
                window.setNeedsPopoverDisplay()
                return 0
            }
            if let rt = window.renderTarget {
                rt.resize(size: NSSize(width: newWidth, height: newHeight))
            } else {
                window.renderTarget = D2DNativeRenderTarget(hwnd: UnsafeMutableRawPointer(hwnd), size: NSSize(width: newWidth, height: newHeight))
            }
            #else
            window.renderTarget?.resize(size: NSSize(width: newWidth, height: newHeight))
            #endif
            InvalidateRect(hwnd, nil, false)
            #if canImport(WinSDK)
            UpdateWindow(hwnd)
            #endif
            let resized = Notification(name: NSWindow.didResizeNotification, object: window)
            window.pendingDelegate?.windowDidResize(resized)
            NotificationCenter.default.post(resized)
            return 0

        case UINT(WM_MOVE):
            // The frame of a window is where it is on the screen, as in AppKit.
            if !IsIconic(hwnd) {
                var shown = RECT()
                GetWindowRect(hwnd, &shown)
                window.frame.origin = NSPoint(x: Double(shown.left), y: Double(shown.top))
            }
            // A sheet goes with the window it is over, and so do the popovers.
            window.placeAttachedSheet()
            window.placeAttachedPopovers()
            let moved = Notification(name: NSWindow.didMoveNotification, object: window)
            window.pendingDelegate?.windowDidMove(moved)
            NotificationCenter.default.post(moved)
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_ENTERSIZEMOVE):
            SetTimer(hwnd, 1, 16, nil)
            return 0

        case UINT(WM_EXITSIZEMOVE):
            KillTimer(hwnd, 1)
            #if canImport(WinSDK)
            ReleaseCapture()
            InvalidateRect(hwnd, nil, false)
            #endif
            return 0

        case UINT(WM_PAINT):
            #if canImport(WinSDK)
            if IsIconic(hwnd) {
                var ps = PAINTSTRUCT()
                BeginPaint(hwnd, &ps)
                EndPaint(hwnd, &ps)
                return 0
            }
            #endif
            var ps = PAINTSTRUCT()
            let hdc = BeginPaint(hwnd, &ps)
            let dirtyRect = NSRect(
                x: Double(ps.rcPaint.left),
                y: Double(ps.rcPaint.top),
                width: Double(ps.rcPaint.right - ps.rcPaint.left),
                height: Double(ps.rcPaint.bottom - ps.rcPaint.top)
            )
            // Direct2D BeginDraw cycle
            if let rt = window.renderTarget {
                rt.beginDraw()
                if window.isPopoverWindow {
                    rt.clear(color: CGColor(red: 0, green: 0, blue: 0, alpha: 0))
                    window.paintPopoverBubble(in: rt)
                } else if window.isSidebarBackdropActive, window.sidebarBackdropWidth > 0 {
                    // Leave the sidebar strip transparent so Windows 11 DWM Acrylic shines through;
                    // paint the rest of the window with the opaque window background.
                    rt.clear(color: CGColor(red: 0, green: 0, blue: 0, alpha: 0))
                    let sbW = window.sidebarBackdropWidth
                    let fullW = window.frame.size.width
                    let fullH = window.frame.size.height
                    if fullW > sbW {
                        (rt as? D2DNativeRenderTarget)?.fillRectangle(
                            CGRect(x: sbW, y: 0, width: fullW - sbW, height: fullH),
                            color: window.windowsBackground
                        )
                    }
                } else {
                    rt.clear(color: window.windowsBackground)
                }
                
                // Draw user hosted content, and what it holds over it.
                window.contentView?.display(dirtyRect, in: rt)

                // Titlebar background (and plain-window centered title when no toolbar is active).
                if window.hasOwnTitlebar { window.paintTitlebarBackground(in: rt) }

                // The items and the title/subtitle of the toolbar.
                window.paintToolbar(in: rt, dirtyRect: dirtyRect)

                // macOS traffic light buttons on top of titlebar/toolbar.
                if window.hasOwnTitlebar { window.paintTrafficLights(in: rt) }

                // Dimmed under a sheet, title bar included.
                window.paintSheetDimming(in: rt)

                // Direct2D EndDraw cycle & buffer presentation
                let success = rt.endDraw()
                #if canImport(WinSDK)
                if !success, !window.isPopoverWindow {
                    // Render target lost or failed, recreate on next frame
                    let currentSize = NSSize(width: window.frame.size.width, height: window.frame.size.height)
                    if currentSize.width > 0 && currentSize.height > 0 {
                        // Release the previous DirectComposition target before binding a new one to the same HWND.
                        window.renderTarget = nil
                        window.renderTarget = D2DNativeRenderTarget(hwnd: UnsafeMutableRawPointer(hwnd), size: currentSize)
                        // The frame that failed is not on the screen: it is drawn again with the new target.
                        InvalidateRect(hwnd, nil, false)
                    }
                }
                #endif
            }
            EndPaint(hwnd, &ps)
            return 0

        case UINT(WM_CLOSE):
            // A sheet is closed by what it shows, as on the Mac: Alt+F4 does not take it away.
            if window.sheetParent != nil { return 0 }
            // A popover closes as when Escape is pressed.
            if let popover = window.popover {
                popover.performClose(nil)
                return 0
            }
            window.close()
            return 0

        case UINT(WM_DESTROY):
            window.detachSheetsOnClose()
            window.closeAttachedPopoversOnClose()
            let key = UInt(bitPattern: hwnd)
            if WindowsDnDRouter.shared.routes[key] != nil {
                WindowsDnDRouter.shared.unregister(hwnd: key)
            }
            WindowsUIA.shared.detach(hwnd: key)
            window.renderTarget = nil
            window.hwnd = nil
            SetWindowLongPtrW(hwnd, GWLP_USERDATA, 0)
            #if canImport(WinSDK)
            NSApplication.shared.windows.removeAll { $0 === window }
            let app = NSApplication.shared
            if ProcessInfo.processInfo.environment["ATOMICKIT_TRACE_CLOSE"] == "1" {
                let remaining = app.windows.map {
                    "\(type(of: $0)) title=\($0.title) visible=\($0.isVisible) minimized=\($0.isMiniaturized) style=\($0.styleMask)"
                }
                let message = (["WM_DESTROY title=\(window.title) remaining=\(remaining.count)"] + remaining).joined(separator: "\n") + "\n"
                traceWindowClose(message)
            }
            if window.terminationState.kind == .document,
               shouldTerminateAfterClosingWindow(remaining: app.windows.map(\.terminationState), delegateDecision: {
                   app.shouldTerminateAfterLastWindowClosed(delegate: app.delegate, fallback: true)
               }) {
                PostQuitMessage(0)
            }
            #endif
            return 0

        default:
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)
        }
    }

    #if canImport(WinSDK)
    /// GUI executables may have no stderr handle. Keep the opt-in trace in the temporary directory as well.
    private static func traceWindowClose(_ message: String) {
        let data = Data(message.utf8)
        try? FileHandle.standardError.write(contentsOf: data)
        let process = ProcessInfo.processInfo
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("AtomicKit-close-\(process.processIdentifier).log")
        if !FileManager.default.fileExists(atPath: url.path) { FileManager.default.createFile(atPath: url.path, contents: nil) }
        guard let file = try? FileHandle(forWritingTo: url) else { return }
        defer { try? file.close() }
        _ = try? file.seekToEnd()
        try? file.write(contentsOf: data)
    }
    #endif

    /// The Win32 state of the window, made the first time it is asked for.
    var win32: Win32WindowState {
        if let state = platformState as? Win32WindowState { return state }
        let state = Win32WindowState()
        platformState = state
        return state
    }

    public package(set) var hwnd: HWND? {
        get { win32.hwnd }
        set { win32.hwnd = newValue }
    }
    /// Tracks miniaturized state transitions for `didMiniaturizeNotification` / `didDeminiaturizeNotification`.
    package var wasMiniaturized: Bool {
        get { win32.wasMiniaturized }
        set { win32.wasMiniaturized = newValue }
    }
    /// The popover it shows.
    var popover: NSPopover? {
        get { win32.popover }
        set { win32.popover = newValue }
    }
    /// Where its bubble is, when it is the window of a popover.
    var popoverBubble: WindowsPopoverBubble? {
        get { win32.popoverBubble }
        set { win32.popoverBubble = newValue }
    }
    /// Whether the window of a popover is to be drawn again.
    var isPopoverDisplayPending: Bool {
        get { win32.isPopoverDisplayPending }
        set { win32.isPopoverDisplayPending = newValue }
    }
    /// Width of the leading translucent sidebar backdrop strip on Windows 11 (0 = disabled).
    package var sidebarBackdropWidth: Double {
        get { win32.sidebarBackdropWidth }
        set { win32.sidebarBackdropWidth = newValue }
    }
    /// Last width requested by the hosted split view, preserved across `WM_SETTINGCHANGE` transparency toggles.
    package var requestedSidebarBackdropWidth: Double {
        get { win32.requestedSidebarBackdropWidth }
        set { win32.requestedSidebarBackdropWidth = newValue }
    }
    /// Whether Windows 11 DWM Acrylic backdrop is currently active for the sidebar.
    package var isSidebarBackdropActive: Bool {
        get { win32.isSidebarBackdropActive }
        set { win32.isSidebarBackdropActive = newValue }
    }
    package var dwmBackdropApplied: Bool {
        get { win32.dwmBackdropApplied }
        set { win32.dwmBackdropApplied = newValue }
    }
    var painter: WindowsPainter { win32.painter }
    /// Where the items and the title of the toolbar go, when the title bar is over the content.
    var toolbarLayout: WindowsToolbarLayout { win32.toolbarLayout }
    package var isTrackingPointer: Bool {
        get { win32.isTrackingPointer }
        set { win32.isTrackingPointer = newValue }
    }
    package var hasMouseCapture: Bool {
        get { win32.hasMouseCapture }
        set { win32.hasMouseCapture = newValue }
    }
    package var lastDragPaintTime: Double {
        get { win32.lastDragPaintTime }
        set { win32.lastDragPaintTime = newValue }
    }

    package func createNativeWindow() {
        // The window of the system and the backend that speaks to it come together, so there is one when there is the other.
        defer {
            if hwnd != nil, backend == nil { backend = Win32WindowBackend(window: self) }
            updateDropTarget()
        }
        let className = "SAGCustomChromeWindowHostClass"
        let hInstance = GetModuleHandleW(nil)
        NSWindow.registerWindowClassIfNeeded(hInstance: hInstance)
        
        if isPopoverWindow { return createPopoverWindow(className: className, hInstance: hInstance) }
        if isNonActivatingPanel { return createNonActivatingPanelWindow(className: className, hInstance: hInstance) }
        var dwStyle: DWORD = DWORD(WS_OVERLAPPED | WS_CAPTION | WS_THICKFRAME)
        if styleMask.contains(.miniaturizable) {
            dwStyle |= DWORD(WS_MINIMIZEBOX)
        }
        if canZoom {
            dwStyle |= DWORD(WS_MAXIMIZEBOX)
        }

        className.withCString(encodedAs: UTF16.self) { classPtr in
            title.withCString(encodedAs: UTF16.self) { titlePtr in
                // WS_EX_NOREDIRECTIONBITMAP (0x00200000) suppresses the opaque black GDI redirection surface
                // so DWM Acrylic/Mica backdrops show cleanly through transparent DirectComposition pixels.
                let hwnd = CreateWindowExW(
                    DWORD(WS_EX_APPWINDOW) | DWORD(0x0020_0000),
                    classPtr,
                    titlePtr,
                    dwStyle,
                    Int32(frame.origin.x),
                    Int32(frame.origin.y),
                    Int32(frame.size.width),
                    Int32(frame.size.height),
                    nil,
                    nil,
                    hInstance,
                    nil
                )
                self.hwnd = hwnd

                if let hwnd {
                    let ptr = Int(bitPattern: Unmanaged.passUnretained(self).toOpaque())
                    SetWindowLongPtrW(hwnd, GWLP_USERDATA, LONG_PTR(ptr))
                    updateDwmDarkMode(hwnd)
                }

                var margins = MARGINS(cxLeftWidth: 1, cxRightWidth: 1, cyTopHeight: 1, cyBottomHeight: 1)
                DwmExtendFrameIntoClientArea(hwnd, &margins)
                SetWindowPos(hwnd, nil, 0, 0, 0, 0, UINT(SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED))

                if let hwnd, self.renderTarget == nil {
                    var client = RECT()
                    GetClientRect(hwnd, &client)
                    let cw = max(1.0, Double(client.right - client.left))
                    let ch = max(1.0, Double(client.bottom - client.top))
                    let initialSize = NSSize(width: cw > 1 ? cw : max(1.0, Double(frame.size.width)),
                                             height: ch > 1 ? ch : max(1.0, Double(frame.size.height)))
                    self.renderTarget = D2DNativeRenderTarget(hwnd: UnsafeMutableRawPointer(hwnd), size: initialSize)
                }
            }
        }
    }

    /// A popup window with no frame that shows a bitmap with alpha: where nothing is drawn, the pointer goes through.
    private func createPopoverWindow(className: String, hInstance: HINSTANCE?) {
        className.withCString(encodedAs: UTF16.self) { classPtr in
            hwnd = CreateWindowExW(DWORD(WS_EX_LAYERED | WS_EX_TOOLWINDOW), classPtr, nil, DWORD(0x8000_0000) /* WS_POPUP */,
                                   Int32(frame.origin.x), Int32(frame.origin.y), Int32(max(1, frame.size.width)), Int32(max(1, frame.size.height)),
                                   nil, nil, hInstance, nil)
        }
        guard let hwnd else { return }
        SetWindowLongPtrW(hwnd, GWLP_USERDATA, LONG_PTR(Int(bitPattern: Unmanaged.passUnretained(self).toOpaque())))
        renderTarget = D2DNativeRenderTarget(layeredWindow: UnsafeMutableRawPointer(hwnd),
                                             size: NSSize(width: max(1, frame.size.width), height: max(1, frame.size.height)))
    }

    /// A borderless popup window that never takes focus from its owner (e.g. text input suggestions).
    private func createNonActivatingPanelWindow(className: String, hInstance: HINSTANCE?) {
        className.withCString(encodedAs: UTF16.self) { classPtr in
            hwnd = CreateWindowExW(DWORD(WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE), classPtr, nil, DWORD(0x8000_0000) /* WS_POPUP */,
                                   Int32(frame.origin.x), Int32(frame.origin.y), Int32(max(1, frame.size.width)), Int32(max(1, frame.size.height)),
                                   nil, nil, hInstance, nil)
        }
        guard let hwnd else { return }
        SetWindowLongPtrW(hwnd, GWLP_USERDATA, LONG_PTR(Int(bitPattern: Unmanaged.passUnretained(self).toOpaque())))
        var corners: DWORD = 2
        DwmSetWindowAttribute(hwnd, 33, &corners, DWORD(MemoryLayout<DWORD>.size))
        renderTarget = D2DNativeRenderTarget(hwnd: UnsafeMutableRawPointer(hwnd),
                                             size: NSSize(width: max(1, frame.size.width), height: max(1, frame.size.height)))
    }
}
#endif
