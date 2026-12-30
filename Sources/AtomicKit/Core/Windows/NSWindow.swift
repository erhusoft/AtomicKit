import Foundation
import AtomicGraphics
#if canImport(AppKit)
import AppKit
#endif
#if canImport(WinSDK)
import WinSDK
#endif

// MARK: - Window & Win32 HWND Backing

public enum TitleVisibility: Sendable {
    case visible
    case hidden
}

#if canImport(AppKit)
/// Lightweight `AtomicKit.NSView` proxy around an `AppKit.NSView` so callers can read `bounds` and call `layout()`.
@MainActor
private final class _NativeAppKitViewProxy: NSView {
    unowned let nativeView: AppKit.NSView

    init(nativeView: AppKit.NSView) {
        self.nativeView = nativeView
        super.init(frame: NSRect(
            x: Double(nativeView.frame.origin.x),
            y: Double(nativeView.frame.origin.y),
            width: Double(nativeView.frame.size.width),
            height: Double(nativeView.frame.size.height)
        ))
    }

    override var bounds: NSRect {
        let b = nativeView.bounds
        return NSRect(x: Double(b.origin.x), y: Double(b.origin.y), width: Double(b.size.width), height: Double(b.size.height))
    }

    override func layout() {
        nativeView.layout()
    }
}
#endif

/// A window surface backed by an `HWND` in Win32 (`AppKit.NSWindow`).
open class NSWindow: NSResponder {
    private var _frame: NSRect
    private var _title: String = ""
    private var _subtitle: String = ""
    private var _styleMask: NSWindowStyleMask
    private var _titlebarAppearsTransparent: Bool = false
    private var _titleVisibility: TitleVisibility = .visible
    private var _toolbarStyle: NSWindowToolbarStyle = .automatic
    private var _isMovableByWindowBackground: Bool = false
    private var _isReleasedWhenClosed: Bool = true
    private var _toolbar: NSToolbar?

    // Pending AppKit members: storage so that what an app writes can be read back.
    weak var pendingDelegate: (any NSWindowDelegate)?
    var pendingLevel: Level = .normal
    var pendingHidesOnDeactivate = true
    #if !canImport(AppKit)
    private var standardButtons: [NSWindow.ButtonType: NSButton] = [:]

    /// Returns the standard title bar button for `b`, creating a lightweight proxy button on demand so
    /// visibility (`isHidden`) and state changes are respected by the title bar renderer and hit testing.
    open func standardWindowButton(_ b: NSWindow.ButtonType) -> NSButton? {
        if let existing = standardButtons[b] { return existing }
        let button = NSButton(frame: NSRect(x: 0, y: 0, width: 13, height: 13))
        standardButtons[b] = button
        return button
    }

    /// Whether the standard titlebar button `b` has been explicitly hidden via `standardWindowButton(_:)?.isHidden`.
    func isStandardButtonHidden(_ b: NSWindow.ButtonType) -> Bool {
        standardButtons[b]?.isHidden ?? false
    }
    #endif

    /// Applies `pendingLevel` to the native OS window z-order (`HWND_TOPMOST` / `HWND_NOTOPMOST` on Windows).
    func applyWindowLevel() {
        #if canImport(AppKit)
        nativeAppKitWindow?.level = AppKit.NSWindow.Level(rawValue: pendingLevel.rawValue)
        #elseif canImport(WinSDK)
        guard let hwnd else { return }
        let insertAfter = pendingLevel.rawValue >= Level.floating.rawValue
            ? HWND(bitPattern: -1) /* HWND_TOPMOST */
            : HWND(bitPattern: -2) /* HWND_NOTOPMOST */
        SetWindowPos(hwnd, insertAfter, 0, 0, 0, 0, UINT(SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE))
        #endif
    }

    #if !canImport(AppKit)
    var pendingAlphaValue: AtomicGraphics.CGFloat = 1
    weak var focusedResponder: NSResponder?
    weak var mouseActionView: NSView?
    #endif
    var pendingIdentifier: (any NSUserInterfaceItemIdentification)?

    /// Si la ventana se esconde cuando la app deja de estar activa
    /// (`AppKit.NSWindow.hidesOnDeactivate`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve, pero la ventana no se
    ///   esconde sola todavía.
    public var hidesOnDeactivate: Bool {
        get { AtomicKitPending.note("NSWindow.hidesOnDeactivate"); return pendingHidesOnDeactivate }
        set {
            AtomicKitPending.note("NSWindow.hidesOnDeactivate")
            pendingHidesOnDeactivate = newValue
        }
    }

    public var frame: NSRect {
        get {
            #if canImport(AppKit)
            if let native = nativeAppKitWindow {
                let f = native.frame
                return NSRect(x: Double(f.origin.x), y: Double(f.origin.y), width: Double(f.size.width), height: Double(f.size.height))
            }
            #endif
            return _frame
        }
        set {
            _frame = newValue
            #if canImport(AppKit)
            if let native = nativeAppKitWindow {
                native.setFrame(AppKit.NSRect(x: newValue.origin.x, y: newValue.origin.y, width: newValue.size.width, height: newValue.size.height), display: true)
            }
            #endif
        }
    }

    public var title: String {
        get {
            #if canImport(AppKit)
            if let native = nativeAppKitWindow { return native.title }
            #endif
            return _title
        }
        set {
            _title = newValue
            #if canImport(AppKit)
            nativeAppKitWindow?.title = newValue
            #elseif canImport(WinSDK)
            toolbarItemsDidChange()
            #endif
        }
    }

    public var subtitle: String {
        get {
            #if canImport(AppKit)
            if let native = nativeAppKitWindow { return native.subtitle }
            #endif
            return _subtitle
        }
        set {
            guard newValue != _subtitle else { return }
            _subtitle = newValue
            #if canImport(AppKit)
            nativeAppKitWindow?.subtitle = newValue
            #elseif canImport(WinSDK)
            toolbarItemsDidChange()
            #endif
        }
    }

    public var isVisible: Bool = false

    public var styleMask: NSWindowStyleMask {
        get {
            #if canImport(AppKit)
            if let native = nativeAppKitWindow { return Self.kitStyleMask(from: native.styleMask) }
            #endif
            return _styleMask
        }
        set {
            _styleMask = newValue
            #if canImport(AppKit)
            nativeAppKitWindow?.styleMask = Self.nativeStyleMask(from: newValue)
            #endif
        }
    }

    public var backingType: NSBackingStoreType

    public var titlebarAppearsTransparent: Bool {
        get {
            #if canImport(AppKit)
            if let native = nativeAppKitWindow { return native.titlebarAppearsTransparent }
            #endif
            return _titlebarAppearsTransparent
        }
        set {
            _titlebarAppearsTransparent = newValue
            #if canImport(AppKit)
            nativeAppKitWindow?.titlebarAppearsTransparent = newValue
            #endif
        }
    }

    public var titleVisibility: TitleVisibility {
        get {
            #if canImport(AppKit)
            if let native = nativeAppKitWindow { return native.titleVisibility == .hidden ? .hidden : .visible }
            #endif
            return _titleVisibility
        }
        set {
            _titleVisibility = newValue
            #if canImport(AppKit)
            nativeAppKitWindow?.titleVisibility = newValue == .hidden ? .hidden : .visible
            #elseif canImport(WinSDK)
            toolbarItemsDidChange()
            #endif
        }
    }

    public var toolbarStyle: NSWindowToolbarStyle {
        get {
            #if canImport(AppKit)
            if let native = nativeAppKitWindow {
                switch native.toolbarStyle {
                case .automatic: return .automatic
                case .expanded: return .expanded
                case .preference: return .preference
                case .unified: return .unified
                case .unifiedCompact: return .unifiedCompact
                @unknown default: return .automatic
                }
            }
            #endif
            return _toolbarStyle
        }
        set {
            let changed = _toolbarStyle != newValue
            _toolbarStyle = newValue
            #if canImport(AppKit)
            if let native = nativeAppKitWindow {
                switch newValue {
                case .automatic: native.toolbarStyle = .automatic
                case .expanded: native.toolbarStyle = .expanded
                case .preference: native.toolbarStyle = .preference
                case .unified: native.toolbarStyle = .unified
                case .unifiedCompact: native.toolbarStyle = .unifiedCompact
                }
            }
            #elseif canImport(WinSDK)
            if changed {
                placeContent()
                toolbarItemsDidChange()
            }
            #endif
        }
    }

    public var isMovableByWindowBackground: Bool {
        get {
            #if canImport(AppKit)
            if let native = nativeAppKitWindow { return native.isMovableByWindowBackground }
            #endif
            return _isMovableByWindowBackground
        }
        set {
            _isMovableByWindowBackground = newValue
            #if canImport(AppKit)
            nativeAppKitWindow?.isMovableByWindowBackground = newValue
            #endif
        }
    }

    public var isReleasedWhenClosed: Bool {
        get {
            #if canImport(AppKit)
            if let native = nativeAppKitWindow { return native.isReleasedWhenClosed }
            #endif
            return _isReleasedWhenClosed
        }
        set {
            _isReleasedWhenClosed = newValue
            #if canImport(AppKit)
            nativeAppKitWindow?.isReleasedWhenClosed = newValue
            #endif
        }
    }

    /// Whether the window keeps the app from quitting while it is shown, as the sheets and alerts that are not over yet.
    public var preventsApplicationTerminationWhenModal: Bool = false

    /// Whether the window is drawn without transparency. The sheets and alerts are not, so that their edges go with the
    /// roundness of the system.
    public var isOpaque: Bool = true

    public var toolbar: NSToolbar? {
        get {
            #if canImport(AppKit)
            if let nativeToolbar = nativeAppKitWindow?.toolbar {
                return NSToolbar.fromNative(nativeToolbar)
            }
            #endif
            return _toolbar
        }
        set {
            let changed = _toolbar !== newValue
            _toolbar = newValue
            #if canImport(AppKit)
            if let native = nativeAppKitWindow {
                if let newValue {
                    newValue.attach(toNativeWindow: native)
                } else {
                    native.toolbar = nil
                }
            }
            #elseif canImport(WinSDK)
            if changed {
                placeContent()
                toolbarItemsDidChange()
            }
            #endif
        }
    }

    public var contentLayoutRect: NSRect {
        #if canImport(AppKit)
        if let native = nativeAppKitWindow {
            let r = native.contentLayoutRect
            return NSRect(x: Double(r.origin.x), y: Double(r.origin.y), width: Double(r.size.width), height: Double(r.size.height))
        }
        #endif
        return NSRect(origin: .zero, size: frame.size)
    }

    public var minSize: NSSize = NSSize(width: 240, height: 180)
    public var maxSize: NSSize = NSSize(width: 10000, height: 10000)

    /// Tracks whether the mouse is hovering over the window traffic light buttons.
    public var isTrafficLightHovered: Bool = false

    /// Tracks whether this window is the key (focused) window.
    public var isKeyWindow: Bool = false

    #if canImport(WinSDK)
    public private(set) var hwnd: HWND?

    /// Whether it is the window of a popover: no frame, and see-through but for the bubble.
    private(set) var isPopoverWindow = false
    /// Whether it is a non-activating popup panel (e.g. text suggestions): never steals focus from its owner.
    private(set) var isNonActivatingPanel = false
    /// Tracks miniaturized state transitions for `didMiniaturizeNotification` / `didDeminiaturizeNotification`.
    private var wasMiniaturized = false
    /// The popover it shows.
    weak var popover: NSPopover?
    /// Where its bubble is, when it is the window of a popover.
    var popoverBubble: WindowsPopoverBubble?
    /// Whether the window of a popover is to be drawn again.
    var isPopoverDisplayPending = false

    public static let willCloseNotification = Notification.Name("NSWindowWillCloseNotification")
    public static let didMiniaturizeNotification = Notification.Name("NSWindowDidMiniaturizeNotification")
    public static let didDeminiaturizeNotification = Notification.Name("NSWindowDidDeminiaturizeNotification")
    public static let didChangeVisibilityNotification = Notification.Name("NSWindowDidChangeVisibilityNotification")

    public var isMiniaturized: Bool { hwnd.map { IsIconic($0) } ?? false }

    private var terminationState: WindowTerminationState {
        let auxiliary = self is NSPanel || isPopoverWindow || isNonActivatingPanel
            || sheetParent != nil || styleMask.contains(.utilityWindow)
        return WindowTerminationState(kind: auxiliary ? .auxiliary : .document,
                                      isVisible: isVisible, isMiniaturized: isMiniaturized)
    }

    /// Full monitor bounds and work area (excluding taskbar) in top-left screen coordinates.
    public var screenMetrics: (bounds: NSRect, visible: NSRect) {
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

    /// Sets window z-order level: `> 0` topmost (floating/modal), `0` normal, `< 0` bottom (desktop).
    public func setTopLevel(_ level: Int) {
        guard let hwnd else { return }
        let insertAfter: HWND? = level > 0 ? HWND(bitPattern: -1) /* HWND_TOPMOST */
            : level < 0 ? HWND(bitPattern: 1) /* HWND_BOTTOM */
            : HWND(bitPattern: -2) /* HWND_NOTOPMOST */
        SetWindowPos(hwnd, insertAfter, 0, 0, 0, 0, UINT(SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE))
    }

    /// Applies SwiftUI `WindowBehaviors` to the native Win32 style flags and custom chrome buttons.
    public func applyWindowBehaviors(canClose: Bool, canMinimize: Bool, canZoom: Bool, canResize: Bool) {
        var mask = styleMask
        if canClose { mask.insert(.closable) } else { mask.remove(.closable) }
        if canMinimize { mask.insert(.miniaturizable) } else { mask.remove(.miniaturizable) }
        if canResize { mask.insert(.resizable) } else { mask.remove(.resizable) }
        styleMask = mask
        guard let hwnd else { return }
        var style = GetWindowLongPtrW(hwnd, GWL_STYLE)
        if canMinimize { style |= LONG_PTR(WS_MINIMIZEBOX) } else { style &= ~LONG_PTR(WS_MINIMIZEBOX) }
        if canZoom && canResize { style |= LONG_PTR(WS_MAXIMIZEBOX) } else { style &= ~LONG_PTR(WS_MAXIMIZEBOX) }
        if canResize { style |= LONG_PTR(WS_THICKFRAME) } else { style &= ~LONG_PTR(WS_THICKFRAME) }
        SetWindowLongPtrW(hwnd, GWL_STYLE, style)
        InvalidateRect(hwnd, nil, false)
    }

    /// Creates a non-activating borderless popup panel (e.g. for text input suggestions).
    public convenience init(nonActivatingPanelRect contentRect: NSRect) {
        self.init(contentRect: contentRect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        self.isNonActivatingPanel = true
        self.minSize = .zero
        self.createNativeWindow()
    }

    /// Shows a non-activating panel owned by `parent` without stealing keyboard focus.
    public func orderFrontNonActivating(ownedBy parent: NSWindow) {
        ensureNativeWindow()
        self.isVisible = true
        guard let hwnd else { return }
        if let parentHwnd = parent.hwnd {
            SetWindowLongPtrW(hwnd, GWLP_HWNDPARENT, LONG_PTR(Int(bitPattern: UnsafeRawPointer(parentHwnd))))
        }
        ShowWindow(hwnd, SW_SHOWNOACTIVATE)
        InvalidateRect(hwnd, nil, false)
        UpdateWindow(hwnd)
    }

    /// Makes the window of the system if there is none yet: one that was asked for deferred is made when it is
    /// shown, as on the Mac.
    func ensureNativeWindow() {
        guard hwnd == nil, backend == nil else { return }
        createNativeWindow()
    }

    /// The look the window asked for, or `nil` to follow the one of Windows.
    public var appearance: NSAppearance? {
        didSet {
            guard appearance != oldValue else { return }
            if isPopoverWindow { setNeedsPopoverDisplay() } else if let hwnd {
                updateDwmDarkMode(hwnd)
                InvalidateRect(hwnd, nil, false)
            }
            // On the Mac the views hear of a new effective look by themselves; in Windows the change is
            // announced here, so the hosted views take the scheme again and draw themselves anew.
            contentView?.viewDidChangeEffectiveAppearance()
            toolbarAppearanceDidChange()
        }
    }
    public var isDark: Bool { appearance.map { $0.name == .darkAqua } ?? WindowsAppearance.isDark }

    #if os(Windows)
    /// Whether this is the window that stands for the app, as the main window of AppKit is
    /// (`AppKit.NSWindow.isMainWindow`): not a popover, a panel or a sheet.
    public var isMainWindow: Bool {
        guard !isPopoverWindow, !isNonActivatingPanel, sheetParent == nil else { return false }
        if let key = NSApp.keyWindow { return key === self }
        return NSApp.windows.first === self
    }
    #endif

    func updateDwmDarkMode(_ hwnd: HWND) {
        var dark: DWORD = isDark ? 1 : 0
        DwmSetWindowAttribute(hwnd, 20, &dark, DWORD(MemoryLayout<DWORD>.size))
    }

    /// Width of the leading translucent sidebar backdrop strip on Windows 11 (0 = disabled).
    public private(set) var sidebarBackdropWidth: Double = 0
    /// Last width requested by the hosted split view, preserved across `WM_SETTINGCHANGE` transparency toggles.
    private var requestedSidebarBackdropWidth: Double = 0
    /// Whether Windows 11 DWM Acrylic backdrop is currently active for the sidebar.
    public private(set) var isSidebarBackdropActive: Bool = false
    private var dwmBackdropApplied: Bool = false

    /// Enables or updates the translucent Windows 11 DWM Acrylic backdrop behind the sidebar strip.
    public func setSidebarBackdropWidth(_ width: Double) {
        requestedSidebarBackdropWidth = max(0, width)
        let clamped = WindowsKeyboard.reduceTransparency ? 0 : requestedSidebarBackdropWidth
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
    /// The current pointer position in the window's client coordinates (top-left origin on Windows).
    public var mouseLocationOutsideOfEventStream: NSPoint {
        var pt = POINT()
        guard GetCursorPos(&pt), let hwnd else { return .zero }
        ScreenToClient(hwnd, &pt)
        return NSPoint(x: Double(pt.x), y: Double(pt.y))
    }
    let painter = WindowsPainter()
    /// Where the items and the title of the toolbar go, when the title bar is over the content.
    let toolbarLayout = WindowsToolbarLayout()
    /// Whether the content goes on under the title bar, which then is only its buttons.
    public var isTitlebarOverContent = false {
        didSet { if isTitlebarOverContent != oldValue { placeContent() } }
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
    private var isTrackingPointer = false
    private var hasMouseCapture = false
    private var lastDragPaintTime: Double = 0
    #endif

    #if canImport(Darwin)
    public private(set) var macBridge: MacWindowBridge?
    #endif

    #if canImport(AppKit)
    /// Underlying native `AppKit.NSWindow` when hosting a native `AppKit.NSView` (e.g. `NSHostingView`) on macOS.
    public internal(set) var nativeAppKitWindow: AppKit.NSWindow?
    #endif

    /// Optional backend that receives the surface operations. When set, the window does not touch any native window.
    public var backend: WindowBackend?

    private var nativeWindowDragRequested = false

    /// Associated Direct2D Render Target Backend for hardware acceleration.
    public var renderTarget: (any D2DRenderTargetBackend)?

    public var contentView: NSView? {
        didSet {
            if let oldValue, oldValue !== contentView {
                oldValue.window = nil
                if oldValue.nextResponder === self { oldValue.nextResponder = nil }
                oldValue.viewDidMoveToWindow()
            }
            contentView?.window = self
            contentView?.nextResponder = self
            #if canImport(WinSDK)
            let isUnderTitlebar = reservesTitlebar
            #else
            let isUnderTitlebar = styleMask.contains(.fullSizeContentView)
            #endif
            #if canImport(WinSDK)
            let popoverFrame = popoverContentFrame
            #else
            let popoverFrame: NSRect? = nil
            #endif
            if let popoverFrame {
                contentView?.frame = popoverFrame
            } else if isUnderTitlebar {
                #if canImport(WinSDK)
                let titlebarOffset: Double = reservedTopHeight
                #else
                let titlebarOffset: Double = 38.0
                #endif
                let contentHeight = max(0.0, frame.size.height - titlebarOffset)
                contentView?.frame = NSRect(x: 0, y: titlebarOffset, width: frame.size.width, height: contentHeight)
            } else {
                contentView?.frame = NSRect(x: 0, y: 0, width: frame.size.width, height: frame.size.height)
            }
            contentView?.viewDidMoveToWindow()
        }
    }

    /// Whether the content begins under the title bar that the window draws itself.
    var reservesTitlebar: Bool {
        #if canImport(WinSDK)
        if backend == nil { return hasOwnTitlebar && !isTitlebarOverContent }
        #endif
        return styleMask.contains(.fullSizeContentView)
    }

    #if canImport(WinSDK)
    /// Whether the window has a title bar. On Windows it is always the one drawn here: the one of the system never shows.
    /// A sheet has none, as on the Mac.
    var hasOwnTitlebar: Bool {
        (styleMask.contains(.titled) || styleMask.contains(.fullSizeContentView)) && !isSheetWindow
    }
    #endif

    public init(
        contentRect: NSRect,
        styleMask: NSWindowStyleMask = [.titled, .closable, .resizable, .fullSizeContentView],
        backing: NSBackingStoreType = .buffered,
        defer flag: Bool = false
    ) {
        self._frame = contentRect
        self._styleMask = styleMask
        self.backingType = backing
        super.init()
        NSApplication.shared.windows.append(self)
        #if canImport(WinSDK)
        // Deferred, as on the Mac, the one who asks makes the window once it has set what it is: a panel that
        // does not activate is one before it has a window, or it would have the one of a plain window.
        if !flag { createNativeWindow() }
        #endif
    }

    #if canImport(WinSDK)
    /// The window of a popover: no frame, see-through but for the bubble it draws, and out of the taskbar.
    init(popoverContentRect contentRect: NSRect) {
        self._frame = contentRect
        self._styleMask = .borderless
        self.backingType = .buffered
        self.isPopoverWindow = true
        super.init()
        NSApplication.shared.windows.append(self)
        createNativeWindow()
    }
    #endif

    /// Installs a native platform view (such as `NSHostingView` on macOS or `AtomicKit.NSView`) as this window's content.
    open func setNativeContentView(_ view: AnyObject) {
        if let kitView = view as? NSView {
            self.contentView = kitView
            return
        }
        #if canImport(AppKit)
        guard let nsView = view as? AppKit.NSView else { return }
        let native = ensureNativeAppKitWindow()
        native.contentView = nsView
        self.contentView = _NativeAppKitViewProxy(nativeView: nsView)
        #endif
    }

    /// Centers the window on screen.
    open func center() {
        #if canImport(AppKit)
        nativeAppKitWindow?.center()
        #endif
    }

    #if canImport(AppKit)
    @discardableResult
    open func ensureNativeAppKitWindow() -> AppKit.NSWindow {
        if let existing = nativeAppKitWindow { return existing }
        let rect = AppKit.NSRect(x: _frame.origin.x, y: _frame.origin.y, width: _frame.size.width, height: _frame.size.height)
        let native = AppKit.NSWindow(
            contentRect: rect,
            styleMask: Self.nativeStyleMask(from: _styleMask),
            backing: .buffered,
            defer: false
        )
        native.title = _title
        native.titlebarAppearsTransparent = _titlebarAppearsTransparent
        native.titleVisibility = _titleVisibility == .hidden ? .hidden : .visible
        native.isMovableByWindowBackground = _isMovableByWindowBackground
        native.isReleasedWhenClosed = _isReleasedWhenClosed
        switch _toolbarStyle {
        case .automatic: native.toolbarStyle = .automatic
        case .expanded: native.toolbarStyle = .expanded
        case .preference: native.toolbarStyle = .preference
        case .unified: native.toolbarStyle = .unified
        case .unifiedCompact: native.toolbarStyle = .unifiedCompact
        }
        self.nativeAppKitWindow = native
        return native
    }

    static func nativeStyleMask(from mask: NSWindowStyleMask) -> AppKit.NSWindow.StyleMask {
        var result: AppKit.NSWindow.StyleMask = []
        if mask.contains(.titled) { result.insert(.titled) }
        if mask.contains(.closable) { result.insert(.closable) }
        if mask.contains(.miniaturizable) { result.insert(.miniaturizable) }
        if mask.contains(.resizable) { result.insert(.resizable) }
        if mask.contains(.utilityWindow) { result.insert(.utilityWindow) }
        if mask.contains(.docModalWindow) { result.insert(.docModalWindow) }
        if mask.contains(.nonactivatingPanel) { result.insert(.nonactivatingPanel) }
        if mask.contains(.hudWindow) { result.insert(.hudWindow) }
        if mask.contains(.fullSizeContentView) { result.insert(.fullSizeContentView) }
        return result
    }

    static func kitStyleMask(from mask: AppKit.NSWindow.StyleMask) -> NSWindowStyleMask {
        var result: NSWindowStyleMask = []
        if mask.contains(.titled) { result.insert(.titled) }
        if mask.contains(.closable) { result.insert(.closable) }
        if mask.contains(.miniaturizable) { result.insert(.miniaturizable) }
        if mask.contains(.resizable) { result.insert(.resizable) }
        if mask.contains(.utilityWindow) { result.insert(.utilityWindow) }
        if mask.contains(.docModalWindow) { result.insert(.docModalWindow) }
        if mask.contains(.nonactivatingPanel) { result.insert(.nonactivatingPanel) }
        if mask.contains(.hudWindow) { result.insert(.hudWindow) }
        if mask.contains(.fullSizeContentView) { result.insert(.fullSizeContentView) }
        return result
    }
    #endif

    open func makeKey() {
        let wasKey = isKeyWindow
        if let previous = NSApplication.shared.keyWindow, previous !== self {
            previous.isKeyWindow = false
            #if !canImport(AppKit)
            let resigned = Notification(name: NSWindow.didResignKeyNotification, object: previous)
            previous.pendingDelegate?.windowDidResignKey(resigned)
            NotificationCenter.default.post(resigned)
            #endif
        }
        self.isKeyWindow = true
        NSApplication.shared.keyWindow = self
        #if !canImport(AppKit)
        makeMain()
        if !wasKey {
            let became = Notification(name: NSWindow.didBecomeKeyNotification, object: self)
            pendingDelegate?.windowDidBecomeKey(became)
            NotificationCenter.default.post(became)
        }
        #endif
    }

    open func makeKeyAndOrderFront(_ sender: Any?) {
        #if canImport(WinSDK)
        ensureNativeWindow()
        #endif
        self.isVisible = true
        makeKey()
        if let backend {
            backend.present()
            return
        }
        #if canImport(AppKit)
        if let native = nativeAppKitWindow {
            native.makeKeyAndOrderFront(sender)
            return
        }
        #endif
        #if canImport(Darwin)
        if macBridge == nil {
            macBridge = MacWindowBridge(window: self)
        }
        macBridge?.present()
        #endif
        #if canImport(WinSDK)
        if let hwnd {
            applyWindowLevel()
            SetWindowPos(hwnd, nil, 0, 0, 0, 0, UINT(SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED))
            ShowWindow(hwnd, SW_SHOW)
            SetForegroundWindow(hwnd)
            InvalidateRect(hwnd, nil, false)
            UpdateWindow(hwnd)
        }
        NotificationCenter.default.post(name: NSWindow.didChangeVisibilityNotification, object: self)
        #endif
    }

    open func orderOut(_ sender: Any?) {
        self.isVisible = false
        self.isKeyWindow = false
        if NSApplication.shared.keyWindow === self {
            let next = NSApplication.shared.windows.first(where: { $0 !== self && $0.isVisible })
            NSApplication.shared.keyWindow = next
            next?.isKeyWindow = true
        }
        #if !canImport(AppKit)
        if NSApp.mainWindow === self {
            NSApp.mainWindow = NSApp.windows.first { $0 !== self && $0.isVisible && $0.canBecomeMain }
        }
        #endif
        #if canImport(AppKit)
        nativeAppKitWindow?.orderOut(sender)
        #endif
        #if canImport(WinSDK)
        if let hwnd {
            ShowWindow(hwnd, SW_HIDE)
        }
        NotificationCenter.default.post(name: NSWindow.didChangeVisibilityNotification, object: self)
        #endif
    }

    open func miniaturize(_ sender: Any?) {
        #if canImport(WinSDK)
        ensureNativeWindow()
        #endif
        if let backend {
            backend.miniaturize()
            return
        }
        #if canImport(AppKit)
        if let native = nativeAppKitWindow {
            native.miniaturize(sender)
            return
        }
        #endif
        #if canImport(Darwin)
        macBridge?.miniaturizeNativeWindow()
        #elseif canImport(WinSDK)
        if let hwnd {
            ShowWindow(hwnd, SW_MINIMIZE)
        }
        #endif
    }

    open func zoom(_ sender: Any?) {
        #if canImport(WinSDK)
        ensureNativeWindow()
        #endif
        if let backend {
            backend.zoom()
            return
        }
        #if canImport(AppKit)
        if let native = nativeAppKitWindow {
            native.zoom(sender)
            return
        }
        #endif
        #if canImport(Darwin)
        macBridge?.zoomNativeWindow()
        #elseif canImport(WinSDK)
        if let hwnd {
            if IsZoomed(hwnd) {
                ShowWindow(hwnd, SW_RESTORE)
            } else {
                ShowWindow(hwnd, SW_MAXIMIZE)
            }
        }
        #endif
    }

    open func close() {
        #if !canImport(AppKit)
        let closing = Notification(name: NSWindow.willCloseNotification, object: self)
        pendingDelegate?.windowWillClose(closing)
        NotificationCenter.default.post(closing)
        #endif
        self.orderOut(nil)
        if let backend {
            backend.close()
            self.backend = nil
            NSApplication.shared.windows.removeAll { $0 === self }
            return
        }
        #if canImport(AppKit)
        if let native = nativeAppKitWindow {
            native.close()
            nativeAppKitWindow = nil
        }
        #endif
        #if canImport(Darwin)
        macBridge?.close()
        macBridge = nil
        #endif
        #if canImport(WinSDK)
        detachSheetsOnClose()
        closeAttachedPopoversOnClose()
        if let hwnd {
            let key = UInt(bitPattern: hwnd)
            if WindowsDnDRouter.shared.routes[key] != nil {
                WindowsDnDRouter.shared.unregister(hwnd: key)
            }
            WindowsUIA.shared.detach(hwnd: key)
            self.hwnd = nil
            self.renderTarget = nil
            DestroyWindow(hwnd)
        } else {
            self.renderTarget = nil
        }
        #endif
        if contentView != nil {
            contentView = nil
        }
        NSApplication.shared.windows.removeAll { $0 === self }
    }

    #if canImport(WinSDK)
    /// The Win32 window keeps an unretained pointer to this object in `GWLP_USERDATA`. If the object goes away without
    /// `close()`, the window would outlive it with a dangling pointer, and the next message it gets (for example the
    /// activation Windows sends when another window is destroyed) would crash. Clearing the pointer first makes
    /// `WM_DESTROY` take the plain `DefWindowProcW` path. Windows only.
    isolated deinit {
        if let hwnd {
            SetWindowLongPtrW(hwnd, GWLP_USERDATA, 0)
            DestroyWindow(hwnd)
        }
    }
    #endif

    /// Mueve la ventana a la posición indicada (coordenadas de pantalla).
    /// En macOS delega en el `MacWindowBridge` (ventana nativa creada por AtomicKit).
    /// En Windows usa `MoveWindow` de Win32.
    open func move(to point: NSPoint) {
        if let backend {
            backend.move(to: point)
            return
        }
        #if canImport(Darwin)
        macBridge?.moveNativeWindow(to: point)
        #elseif canImport(WinSDK)
        if let hwnd {
            MoveWindow(hwnd, Int32(point.x), Int32(point.y), Int32(frame.size.width), Int32(frame.size.height), true)
        }
        #endif
    }

    /// Requests that the native backend begin dragging this window from the current mouse-down event.
    @_spi(NativeWindowDrag)
    public func requestNativeWindowDrag() {
        nativeWindowDragRequested = true
    }

    func consumeNativeWindowDragRequest() -> Bool {
        defer { nativeWindowDragRequested = false }
        return nativeWindowDragRequested
    }

    /// Resizes the window's content area, clamping to `minSize` and `maxSize`.
    open func setContentSize(_ size: NSSize) {
        let clampedW = min(max(size.width, minSize.width), maxSize.width)
        let clampedH = min(max(size.height, minSize.height), maxSize.height)
        let clamped = NSSize(width: clampedW, height: clampedH)
        #if canImport(AppKit)
        if let native = nativeAppKitWindow {
            native.setContentSize(AppKit.NSSize(width: size.width, height: size.height))
            return
        }
        #endif
        self.frame = NSRect(origin: frame.origin, size: clamped)
        #if canImport(WinSDK)
        if backend == nil {
            placeContent()
        } else {
            contentView?.frame = NSRect(origin: .zero, size: clamped)
        }
        #else
        contentView?.frame = NSRect(origin: .zero, size: clamped)
        #endif
        contentView?.layout()
        if let backend {
            backend.setContentSize(clamped)
            return
        }
        #if canImport(Darwin)
        macBridge?.setNativeContentSize(clamped)
        #elseif canImport(WinSDK)
        if let hwnd {
            SetWindowPos(hwnd, nil, 0, 0, Int32(clampedW), Int32(clampedH), UINT(SWP_NOMOVE | SWP_NOZORDER))
        }
        #endif
    }

    /// Evaluates the hit-test result for custom chrome arbitration using window client coordinates.
    open func hitTest(clientPoint: NSPoint) -> NSWindowHitTestResult {
        let isMaximized: Bool
        #if canImport(WinSDK)
        if let hwnd {
            isMaximized = IsZoomed(hwnd)
        } else {
            isMaximized = false
        }
        #else
        isMaximized = false
        #endif

        #if canImport(WinSDK)
        let barHeight = (backend == nil && hasOwnTitlebar) ? effectiveToolbarHeight : 38.0
        let btnLeft = (backend == nil && hasOwnTitlebar) ? trafficLightX : 14.0
        let btnTop = (backend == nil && hasOwnTitlebar) ? (trafficLightY - 0.5) : 12.0
        #else
        let barHeight = 38.0
        let btnLeft = 14.0
        let btnTop = 12.0
        #endif
        return NSWindow.chromeHitTestResult(
            localX: clientPoint.x,
            localY: clientPoint.y,
            width: frame.size.width,
            height: frame.size.height,
            isMaximized: isMaximized,
            titlebarHeight: barHeight,
            trafficLightTop: btnTop,
            trafficLightLeft: btnLeft
        )
    }

    /// The pure chrome arbitration behind ``hitTest(clientPoint:)``: resize borders (unless maximized), then the
    /// titlebar, where the traffic light buttons count as client area. It does not depend on any native window.
    public static func chromeHitTestResult(
        localX: Double,
        localY: Double,
        width: Double,
        height: Double,
        isMaximized: Bool,
        titlebarHeight: Double = 38.0,
        trafficLightTop: Double = 12.0,
        trafficLightLeft: Double = 14.0
    ) -> NSWindowHitTestResult {
        let resizeBorderWidth: Double = 5.0

        if !isMaximized {
            // Check resize borders around client bounds only when not maximized
            let isLeft = localX < resizeBorderWidth
            let isRight = localX >= width - resizeBorderWidth
            let isTop = localY < resizeBorderWidth
            let isBottom = localY >= height - resizeBorderWidth

            if isTop && isLeft { return .topLeft }
            if isTop && isRight { return .topRight }
            if isBottom && isLeft { return .bottomLeft }
            if isBottom && isRight { return .bottomRight }
            if isLeft { return .left }
            if isRight { return .right }
            if isTop { return .top }
            if isBottom { return .bottom }
        }

        if localY <= titlebarHeight {
            let btnTop = trafficLightTop
            let btnBottom = trafficLightTop + 14.0
            if localY >= btnTop && localY <= btnBottom {
                if localX >= trafficLightLeft && localX <= trafficLightLeft + 14.0 {
                    return .client
                } else if localX >= trafficLightLeft + 20.0 && localX <= trafficLightLeft + 34.0 {
                    return .client
                } else if localX >= trafficLightLeft + 40.0 && localX <= trafficLightLeft + 54.0 {
                    return .client
                }
            }
            return .caption
        }

        return .client
    }

    /// Backwards-compatible overload taking screen coordinates.
    open func hitTest(screenPoint: NSPoint) -> NSWindowHitTestResult {
        let clientPoint = NSPoint(x: screenPoint.x - frame.origin.x, y: screenPoint.y - frame.origin.y)
        return hitTest(clientPoint: clientPoint)
    }

    /// Dispatches an event into the view responder chain.
    open func sendEvent(_ event: NSEvent) {
        #if os(Windows)
        // The monitors of the app may take the event for itself before any view hears of it.
        event.window = self
        if NSEvent.throughLocalMonitors(event) == nil { return }
        // The items of the toolbar take the events over them; the content, the others.
        guard let contentView = toolbarTarget(for: event) ?? self.contentView else { return }
        #else
        guard let contentView else { return }
        #endif
        #if os(Windows)
        let eventView = actionEventView(for: event, root: contentView)
        let localPoint = eventView.actionLocation(fromWindow: event.locationInWindow)
        #else
        let eventView = contentView
        let localPoint = eventView.convert(event.locationInWindow, from: nil)
        #endif
        let localEvent = NSEvent(
            type: event.type,
            location: localPoint,
            modifierFlags: event.modifierFlags,
            timestamp: event.timestamp,
            windowNumber: event.windowNumber,
            characters: event.characters,
            keyCode: event.keyCode,
            deltaX: event.deltaX,
            deltaY: event.deltaY,
            clickCount: event.clickCount
        )
        #if os(Windows)
        localEvent.isARepeat = event.isARepeat
        localEvent.window = self
        if event.type == .rightMouseDown { return eventView.rightMouseDown(with: localEvent) }
        if event.type == .mouseExited { return eventView.mouseExited(with: localEvent) }
        #endif

        switch event.type {
        case .leftMouseDown:
            eventView.mouseDown(with: localEvent)
        case .leftMouseUp:
            eventView.mouseUp(with: localEvent)
        case .mouseMoved:
            eventView.mouseMoved(with: localEvent)
        case .leftMouseDragged:
            eventView.mouseDragged(with: localEvent)
        case .scrollWheel:
            eventView.scrollWheel(with: localEvent)
        case .keyDown:
            #if !canImport(AppKit)
            (focusedResponder == nil ? eventView : firstResponder)?.keyDown(with: localEvent)
            #else
            eventView.keyDown(with: localEvent)
            #endif
        case .keyUp:
            #if !canImport(AppKit)
            (focusedResponder == nil ? eventView : firstResponder)?.keyUp(with: localEvent)
            #else
            eventView.keyUp(with: localEvent)
            #endif
        default:
            break
        }
    }

    #if canImport(WinSDK)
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
            if let handler = NSWindowInterop.uiaGetObject {
                let result = handler(hwnd, Int64(wParam), Int64(lParam))
                if result != 0 { return LRESULT(truncatingIfNeeded: result) }
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(0x81A1) /* ATKWIN_UIA_INVOKE */:
            // UIA invoked the button with the id in wParam: the views run what it does.
            NSWindowInterop.uiaInvoke?(hwnd, Int(clamping: Int64(bitPattern: wParam)))
            return 0

        case UINT(WM_ACTIVATE):
            if wParam & 0xFFFF == WPARAM(WA_INACTIVE) {
                if window.isKeyWindow {
                    window.isKeyWindow = false
                    let resigned = Notification(name: NSWindow.didResignKeyNotification, object: window)
                    window.pendingDelegate?.windowDidResignKey(resigned)
                    NotificationCenter.default.post(resigned)
                }
                window.resignedForPopovers(to: HWND(bitPattern: Int(lParam)))
            } else if window.isVisible, window.backend == nil,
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
            // The characters it types are already waiting: they come together with the key.
            var typed: [UInt16] = [], next = MSG()
            let characters = uMsg == UINT(WM_KEYDOWN) ? UINT(WM_CHAR) : UINT(WM_SYSCHAR)
            while PeekMessageW(&next, hwnd, characters, characters, UINT(PM_REMOVE)) { typed.append(UInt16(truncatingIfNeeded: next.wParam)) }
            let event = NSEvent(type: .keyDown, location: .zero, modifierFlags: WindowsEventLoop.modifiers, timestamp: WindowsEventLoop.time,
                                characters: typed.isEmpty ? nil : String(decoding: typed, as: UTF16.self), keyCode: UInt16(truncatingIfNeeded: wParam))
            event.isARepeat = lParam & (1 << 30) != 0
            window.sendEvent(event)
            // Alt+F4 and the like are of the system.
            return uMsg == UINT(WM_SYSKEYDOWN) ? DefWindowProcW(hwnd, uMsg, wParam, lParam) : 0

        case UINT(WM_CHAR):
            // What an input method typed.
            window.sendEvent(NSEvent(type: .keyDown, location: .zero, timestamp: WindowsEventLoop.time,
                                     characters: String(decoding: [UInt16(truncatingIfNeeded: wParam)], as: UTF16.self)))
            return 0

        case UINT(WM_KEYUP):
            window.sendEvent(NSEvent(type: .keyUp, location: .zero, modifierFlags: WindowsEventLoop.modifiers, timestamp: WindowsEventLoop.time,
                                     keyCode: UInt16(truncatingIfNeeded: wParam)))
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

    private func createNativeWindow() {
        let className = "SAGCustomChromeWindowHostClass"
        let hInstance = GetModuleHandleW(nil)
        NSWindow.registerWindowClassIfNeeded(hInstance: hInstance)
        
        if isPopoverWindow { return createPopoverWindow(className: className, hInstance: hInstance) }
        if isNonActivatingPanel { return createNonActivatingPanelWindow(className: className, hInstance: hInstance) }
        var dwStyle: DWORD = DWORD(WS_OVERLAPPED | WS_CAPTION | WS_THICKFRAME)
        if styleMask.contains(.miniaturizable) {
            dwStyle |= DWORD(WS_MINIMIZEBOX)
        }
        if styleMask.contains(.resizable) {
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
    #endif
}

