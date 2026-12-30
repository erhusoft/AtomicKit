import Foundation
import AtomicGraphics
#if canImport(AppKit)
import AppKit
#endif
#if canImport(WinSDK)
import WinSDK
#endif

// MARK: - NSStatusItem & NSStatusBar

/// Lightweight button facade for `NSStatusItem.button`.
@MainActor @preconcurrency
public final class NSStatusBarButton {
    public var title: String = ""
    public var image: NSImage?

    public init() {}
}

/// An individual element displayed in the system menu bar (`AppKit.NSStatusItem`).
@MainActor @preconcurrency
open class NSStatusItem {
    public static let variableLength: Double = -1.0
    public static let squareLength: Double = -2.0

    public var length: Double
    public let isHeadless: Bool
    public let button: NSStatusBarButton? = NSStatusBarButton()
    public var title: String = "" {
        didSet {
            button?.title = title
            syncNativeButton()
        }
    }
    public var symbolName: String? {
        didSet {
            button?.image = symbolName.flatMap { NSImage(systemSymbolName: $0, pointSize: 16) }
            syncNativeButton()
        }
    }
    public var onAction: (() -> Void)?

    #if canImport(AppKit)
    fileprivate var nativeItem: AppKit.NSStatusItem?
    private var actionTarget: _StatusItemActionTarget?
    #elseif canImport(WinSDK)
    fileprivate struct WeakStatusItem { weak var item: NSStatusItem? }
    fileprivate var trayHwnd: HWND?
    fileprivate var trayID: UINT = 0
    fileprivate static var nextTrayID: UINT = 1
    fileprivate static var trayItems: [HWND: WeakStatusItem] = [:]
    private static var trayClassRegistered = false
    private static let trayClassName = Array("AtomicTrayMessageWindow".utf16) + [0]
    private static let trayCallbackMessage = UINT(WM_APP + 1)
    #endif

    public init(length: Double = NSStatusItem.variableLength, headless: Bool = false) {
        self.length = length
        self.isHeadless = headless
        #if canImport(AppKit)
        if !headless {
            let nativeLength: CoreFoundation.CGFloat = length == Self.variableLength
                ? AppKit.NSStatusItem.variableLength
                : (length == Self.squareLength ? AppKit.NSStatusItem.squareLength : CoreFoundation.CGFloat(length))
            let item = AppKit.NSStatusBar.system.statusItem(withLength: nativeLength)
            let target = _StatusItemActionTarget { [weak self] in
                self?.onAction?()
            }
            item.button?.target = target
            item.button?.action = #selector(_StatusItemActionTarget.trigger(_:))
            self.nativeItem = item
            self.actionTarget = target
        }
        #elseif canImport(WinSDK)
        if !headless { installWindowsTrayIcon() }
        #endif
    }

    /// Configures the status item button with an optional SF Symbol name and fallback title.
    public func configureButton(title: String, systemImage: String?) {
        self.title = title
        self.symbolName = systemImage
        syncNativeButton()
    }

    /// Simulates clicking the status item (useful in headless tests).
    public func triggerAction() {
        onAction?()
    }

    private func syncNativeButton() {
        #if canImport(AppKit)
        guard let button = nativeItem?.button else { return }
        if let symbolName,
           let image = AppKit.NSImage(systemSymbolName: symbolName, accessibilityDescription: title) {
            image.isTemplate = true
            button.image = image
            button.title = ""
        } else {
            button.image = nil
            button.title = title
        }
        #elseif canImport(WinSDK)
        updateWindowsTrayTip()
        #endif
    }

    #if canImport(WinSDK)
    private static func registerTrayClassIfNeeded() {
        guard !trayClassRegistered else { return }
        trayClassRegistered = true
        trayClassName.withUnsafeBufferPointer { name in
            var wc = WNDCLASSEXW()
            wc.cbSize = UINT(MemoryLayout<WNDCLASSEXW>.size)
            wc.lpfnWndProc = { hwnd, msg, wParam, lParam in
                if msg == NSStatusItem.trayCallbackMessage, let hwnd {
                    let event = UInt32(lParam & 0xFFFF)
                    if event == UInt32(WM_LBUTTONUP) || event == UInt32(WM_RBUTTONUP) {
                        MainActor.assumeIsolated { NSStatusItem.trayItems[hwnd]?.item?.onAction?() }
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

    private func installWindowsTrayIcon() {
        Self.registerTrayClassIfNeeded()
        let hInstance = GetModuleHandleW(nil)
        let hwnd = Self.trayClassName.withUnsafeBufferPointer { name in
            CreateWindowExW(0, name.baseAddress, nil, 0, 0, 0, 0, 0, HWND(bitPattern: -3) /* HWND_MESSAGE */, nil, hInstance, nil)
        }
        guard let hwnd else { return }
        trayHwnd = hwnd
        trayID = Self.nextTrayID
        Self.nextTrayID &+= 1
        Self.trayItems[hwnd] = WeakStatusItem(item: self)

        var nid = NOTIFYICONDATAW()
        nid.cbSize = DWORD(MemoryLayout<NOTIFYICONDATAW>.size)
        nid.hWnd = hwnd
        nid.uID = trayID
        nid.uFlags = UINT(NIF_MESSAGE | NIF_ICON | NIF_TIP)
        nid.uCallbackMessage = Self.trayCallbackMessage
        nid.hIcon = LoadIconW(nil, UnsafePointer<WCHAR>(bitPattern: 32512) /* IDI_APPLICATION */)
        fillTrayTip(&nid, with: title)
        Shell_NotifyIconW(DWORD(NIM_ADD), &nid)
    }

    private func updateWindowsTrayTip() {
        guard let hwnd = trayHwnd else { return }
        var nid = NOTIFYICONDATAW()
        nid.cbSize = DWORD(MemoryLayout<NOTIFYICONDATAW>.size)
        nid.hWnd = hwnd
        nid.uID = trayID
        nid.uFlags = UINT(NIF_TIP)
        fillTrayTip(&nid, with: title)
        Shell_NotifyIconW(DWORD(NIM_MODIFY), &nid)
    }

    private func fillTrayTip(_ nid: inout NOTIFYICONDATAW, with text: String) {
        let units = Array(text.utf16.prefix(127)) + [0]
        withUnsafeMutableBytes(of: &nid.szTip) { raw in
            let dst = raw.bindMemory(to: WCHAR.self)
            for (i, u) in units.enumerated() where i < dst.count { dst[i] = u }
        }
    }

    fileprivate func removeWindowsTrayIcon() {
        guard let hwnd = trayHwnd else { return }
        var nid = NOTIFYICONDATAW()
        nid.cbSize = DWORD(MemoryLayout<NOTIFYICONDATAW>.size)
        nid.hWnd = hwnd
        nid.uID = trayID
        Shell_NotifyIconW(DWORD(NIM_DELETE), &nid)
        Self.trayItems[hwnd] = nil
        trayHwnd = nil
        DestroyWindow(hwnd)
    }

    isolated deinit {
        removeWindowsTrayIcon()
    }

    /// Screen cursor position when the tray icon was clicked, in top-left screen coordinates.
    public var windowsAnchorPoint: NSPoint {
        var pt = POINT()
        GetCursorPos(&pt)
        return NSPoint(x: Double(pt.x), y: Double(pt.y))
    }
    #endif

    #if canImport(AppKit)
    /// Makes the item as wide as what is drawn in it.
    public func setNativeLength(_ length: Double) {
        self.length = length
        nativeItem?.length = length
    }

    public var nativeButtonView: AppKit.NSView? {
        nativeItem?.button
    }
    #endif
}

#if canImport(AppKit)
@MainActor
private final class _StatusItemActionTarget: NSObject {
    let handler: () -> Void
    init(_ handler: @escaping () -> Void) {
        self.handler = handler
        super.init()
    }

    @objc func trigger(_ sender: Any?) {
        handler()
    }
}
#endif

/// An object that manages a collection of status items displayed within the system menu bar (`AppKit.NSStatusBar`).
@MainActor @preconcurrency
open class NSStatusBar {
    public static let system = NSStatusBar()

    public var isHeadless: Bool = false
    public private(set) var items: [NSStatusItem] = []

    public init(headless: Bool = false) {
        self.isHeadless = headless
    }

    open func statusItem(withLength length: Double) -> NSStatusItem {
        let item = NSStatusItem(length: length, headless: isHeadless)
        items.append(item)
        return item
    }

    open func removeStatusItem(_ item: NSStatusItem) {
        #if canImport(AppKit)
        if let native = item.nativeItem {
            AppKit.NSStatusBar.system.removeStatusItem(native)
            item.nativeItem = nil
        }
        #elseif canImport(WinSDK)
        item.removeWindowsTrayIcon()
        #endif
        items.removeAll { $0 === item }
    }
}

// MARK: - NSPopover

/// A means to display additional content related to existing content on the screen (`AppKit.NSPopover`).
@MainActor @preconcurrency
open class NSPopover {
    public enum Behavior: Int, Sendable, Equatable {
        case applicationDefined = 0
        case transient = 1
        case semitransient = 2
    }

    public enum Edge: Int, Sendable, Equatable {
        case minX = 0
        case minY = 1
        case maxX = 2
        case maxY = 3
    }

    /// The edge of the anchor that the arrow points to, as `SwiftUI.Popover.arrowEdge`: it opens over the anchor
    /// for an arrow to its top or for none, and under it for one to its bottom.
    public enum ArrowEdge: Sendable, Equatable {
        case top
        case bottom
        case leading
        case trailing
    }

    public let isHeadless: Bool
    public var contentSize: NSSize = NSSize(width: 240, height: 180) {
        didSet {
            syncNativePopover()
            #if os(Windows)
            if isShown, contentSize != oldValue { windowsPlace() }
            #endif
        }
    }
    public var behavior: Behavior = .applicationDefined {
        didSet { syncNativePopover() }
    }
    public var contentViewController: NSViewController?
    /// Optional bridged native view (e.g. `NSHostingView`) to host directly inside the popover on macOS.
    public var contentView: AnyObject? {
        didSet {
            syncNativePopover()
            #if os(Windows)
            windowsUpdateContent()
            #endif
        }
    }
    /// The look of what it shows, or `nil` to follow the one of the system.
    public var appearance: NSAppearance? {
        didSet { syncNativePopover() }
    }
    /// Whether the popover comes in and goes away with a transition.
    public var animates: Bool = true
    /// Told when it closes.
    public weak var delegate: (any NSPopoverDelegate)?
    /// The view and the rect of it that it is attached to.
    weak var positioningView: AnyObject?
    var positioningRect = NSRect(x: 0, y: 0, width: 0, height: 0)
    public internal(set) var isShown: Bool = false

    /// Shows it beside `rect` of `view`, with its arrow pointing at the edge of the anchor that `arrowEdge` names, as
    /// `SwiftUI.Popover.arrowEdge`: to its top, or to none, over the anchor; to its bottom, under it. While it is
    /// shown, it only follows the rect it is attached to.
    open func show(relativeTo positioningRect: NSRect, of positioningView: AnyObject, arrowEdge: ArrowEdge?) {
        // Above the anchor is the greater y on the Mac, and the smaller one on Windows.
        #if canImport(AppKit)
        let preferred: Edge = switch arrowEdge {
        case .top, .none: .maxY
        case .bottom: .minY
        case .leading: .minX
        case .trailing: .maxX
        }
        #else
        let preferred: Edge = switch arrowEdge {
        case .top, .none: .minY
        case .bottom: .maxY
        case .leading: .minX
        case .trailing: .maxX
        }
        #endif
        show(relativeTo: positioningRect, of: positioningView, preferredEdge: preferred)
    }

    #if os(Windows)
    /// The window it is shown in, without frame and see-through but for its bubble.
    var windowsWindow: NSWindow?
    /// The view and the rect of it that it is attached to.
    weak var windowsView: NSView?
    var windowsRect = NSRect(x: 0, y: 0, width: 0, height: 0)
    var windowsEdge: Edge = .maxY
    #endif

    #if canImport(AppKit)
    private var nativePopover: AppKit.NSPopover?
    private var nativeRelay: NativePopoverRelay?
    private var shownAnchorRect = AppKit.NSRect.zero
    nonisolated(unsafe) private var clickMonitor: Any?
    #endif

    public init(headless: Bool = false) {
        self.isHeadless = headless
    }

    open func show(relativeTo positioningRect: NSRect, of positioningView: AnyObject, preferredEdge: Edge) {
        self.isShown = true
        self.positioningView = positioningView
        self.positioningRect = positioningRect
        guard !isHeadless else { return }
        #if canImport(AppKit)
        guard let nsView = positioningView as? AppKit.NSView else { return }
        let native = ensureNativePopover()
        let nativeY = nsView.isFlipped
            ? positioningRect.origin.y
            : nsView.bounds.maxY - positioningRect.origin.y - positioningRect.size.height
        let rect = AppKit.NSRect(
            x: positioningRect.origin.x,
            y: nativeY,
            width: positioningRect.size.width,
            height: positioningRect.size.height
        )
        shownAnchorRect = rect
        guard !native.isShown else { return }
        // What it shows is measured for the size it asks for before the popover puts it in its window.
        if let content = contentView as? AppKit.NSView, content.superview == nil {
            content.setFrameSize(AppKit.NSSize(width: contentSize.width, height: contentSize.height))
        }
        native.show(relativeTo: rect, of: nsView, preferredEdge: Self.nativeEdge(preferredEdge, of: nsView))
        if behavior == .transient { monitorOutsideClicks() }
        #elseif os(Windows)
        guard let view = positioningView as? NSView else { return }
        windowsShow(relativeTo: positioningRect, of: view, preferredEdge: preferredEdge)
        #endif
    }

    open func show(relativeTo statusItem: NSStatusItem, preferredEdge: Edge = .minY) {
        self.isShown = true
        guard !isHeadless else { return }
        #if canImport(AppKit)
        guard let button = statusItem.nativeButtonView else { return }
        let native = ensureNativePopover()
        native.show(relativeTo: button.bounds, of: button, preferredEdge: Self.nativeEdge(preferredEdge, of: button))
        #endif
    }

    open func performClose(_ sender: Any?) {
        self.isShown = false
        #if canImport(AppKit)
        stopMonitoringClicks()
        nativePopover?.performClose(sender)
        #elseif os(Windows)
        windowsClose()
        #endif
    }

    open func close() {
        self.isShown = false
        #if canImport(AppKit)
        stopMonitoringClicks()
        nativePopover?.close()
        #elseif os(Windows)
        windowsClose()
        #endif
    }

    private func syncNativePopover() {
        #if canImport(AppKit)
        guard let native = nativePopover else { return }
        native.contentSize = AppKit.NSSize(width: contentSize.width, height: contentSize.height)
        native.animates = animates
        switch behavior {
        case .applicationDefined: native.behavior = .applicationDefined
        case .transient: native.behavior = .transient
        case .semitransient: native.behavior = .semitransient
        }
        if let nsView = contentView as? AppKit.NSView {
            if let appearance { nsView.appearance = appearance.nativeAppearance }
            let controller = native.contentViewController ?? AppKit.NSViewController()
            controller.view = nsView
            native.contentViewController = controller
        }
        #endif
    }

    #if canImport(AppKit)
    private func ensureNativePopover() -> AppKit.NSPopover {
        if let nativePopover {
            syncNativePopover()
            return nativePopover
        }
        let native = AppKit.NSPopover()
        self.nativePopover = native
        let relay = nativeRelay ?? NativePopoverRelay()
        relay.owner = self
        self.nativeRelay = relay
        native.delegate = relay
        syncNativePopover()
        return native
    }

    /// The edge as the popover of the system names it: the system reads it in the coordinates of the view, so in a
    /// flipped one, where the greater y is the lower border, the vertical edges swap to keep the same side.
    private static func nativeEdge(_ edge: Edge, of view: AppKit.NSView) -> NSRectEdge {
        switch (edge, view.isFlipped) {
        case (.minX, _): return .minX
        case (.maxX, _): return .maxX
        case (.minY, false): return .minY
        case (.minY, true): return .maxY
        case (.maxY, false): return .maxY
        case (.maxY, true): return .minY
        }
    }

    /// Watches the clicks of the app while it is shown: a transient popover closes when the pointer is pressed anywhere
    /// else, even when the click is dispatched inside the presenting host, where the popover would keep the focus.
    private func monitorOutsideClicks() {
        guard clickMonitor == nil else { return }
        clickMonitor = AppKit.NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] event in
            MainActor.assumeIsolated {
                self?.dismissIfOutside(event)
            }
            return event
        }
    }

    private func dismissIfOutside(_ event: AppKit.NSEvent) {
        guard isShown, let panelWindow = (contentView as? AppKit.NSView)?.window, event.window !== panelWindow else { return }

        // Let the trigger process its click, so a button with a toggle binding can close the popover once.
        if let anchor = positioningView as? AppKit.NSView, let anchorWindow = anchor.window, event.window === anchorWindow,
           shownAnchorRect.contains(anchor.convert(event.locationInWindow, from: nil)) {
            return
        }

        // Transient popovers can keep focus when a click is dispatched inside the presenting host.
        performClose(nil)
    }

    func stopMonitoringClicks() {
        guard let clickMonitor else { return }
        AppKit.NSEvent.removeMonitor(clickMonitor)
        self.clickMonitor = nil
    }

    /// Tells the owner of the native popover when it closes, as the delegate of the popover does.
    @MainActor private final class NativePopoverRelay: NSObject, AppKit.NSPopoverDelegate {
        weak var owner: NSPopover?

        func popoverWillClose(_ notification: Notification) {
            guard let owner else { return }
            let notice = Notification(name: NSPopover.willCloseNotification, object: owner)
            owner.delegate?.popoverWillClose(notice)
            NotificationCenter.default.post(notice)
        }

        func popoverDidClose(_ notification: Notification) {
            guard let owner else { return }
            owner.isShown = false
            owner.stopMonitoringClicks()
            let notice = Notification(name: NSPopover.didCloseNotification, object: owner)
            owner.delegate?.popoverDidClose(notice)
            NotificationCenter.default.post(notice)
        }
    }
    #endif
}

/// What tells of a popover that closes (`AppKit.NSPopoverDelegate`).
@MainActor public protocol NSPopoverDelegate: AnyObject {
    /// Whether a transient popover may close as the user asks.
    func popoverShouldClose(_ popover: NSPopover) -> Bool
    /// Receives notification after the popover closes.
    func popoverDidClose(_ notification: Notification)

    /// Receives notification before the popover closes.
    func popoverWillClose(_ notification: Notification)
}

extension NSPopoverDelegate {
    public func popoverShouldClose(_ popover: NSPopover) -> Bool { true }
    public func popoverDidClose(_ notification: Notification) {}
    public func popoverWillClose(_ notification: Notification) {}
}

extension NSPopover {
    /// Posted before a popover closes.
    public static let willCloseNotification = Notification.Name("NSPopoverWillCloseNotification")
    /// Posted when a popover has closed.
    public static let didCloseNotification = Notification.Name("NSPopoverDidCloseNotification")
}
