import Foundation
import AtomicGraphics
#if canImport(AppKit)
import AppKit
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
        get {
            let b = nativeView.bounds
            return NSRect(x: Double(b.origin.x), y: Double(b.origin.y), width: Double(b.size.width), height: Double(b.size.height))
        }
        set { nativeView.setBoundsOrigin(CGPoint(x: newValue.origin.x, y: newValue.origin.y)) }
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
    /// The titlebar accessory view controllers, in order (`titlebarAccessoryViewControllers`).
    package var titlebarAccessoryStorage: [AnyObject] = []
    #if !canImport(AppKit)
    /// How the window takes part in full screen and the rest (`collectionBehavior`).
    package var collectionBehaviorStorage = NSWindowCollectionBehavior()
    /// The windows attached to this one (`childWindows`) and the one it is attached to (`parent`).
    package var childWindowStorage: [NSWindow] = []
    package weak var parentWindowStorage: NSWindow?
    #endif

    // Pending AppKit members: storage so that what an app writes can be read back.
    package weak var pendingDelegate: (any NSWindowDelegate)?
    /// The undo manager of the window, made the first time it is asked for.
    private var ownUndoManager: UndoManager?
    #if !canImport(AppKit)
    /// The controller that owns the window (`AppKit.NSWindow.windowController`).
    open weak var windowController: NSWindowController?
    #endif

    /// The undo manager of the window: that of its delegate or, when it gives none, its own
    /// (`AppKit.NSWindow.undoManager`).
    open override var undoManager: UndoManager? {
        #if !canImport(AppKit)
        if let given = pendingDelegate?.windowWillReturnUndoManager(self) { return given }
        // A window of a document undoes what is done to the document.
        if let document = windowController?.document as? NSDocument { return document.undoManager }
        #endif
        if ownUndoManager == nil { ownUndoManager = UndoManager() }
        return ownUndoManager
    }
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
    package func isStandardButtonHidden(_ b: NSWindow.ButtonType) -> Bool {
        standardButtons[b]?.isHidden ?? false
    }
    #endif

    /// Applies `pendingLevel` to the native OS window z-order (`HWND_TOPMOST` / `HWND_NOTOPMOST` on Windows).
    func applyWindowLevel() {
        #if canImport(AppKit)
        nativeAppKitWindow?.level = AppKit.NSWindow.Level(rawValue: pendingLevel.rawValue)
        #else
        backend?.setLevel(pendingLevel)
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
            #elseif os(Windows)
            NSWindow.platform?.toolbarItemsDidChange(in: self)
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
            #elseif os(Windows)
            NSWindow.platform?.toolbarItemsDidChange(in: self)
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
            let old = _styleMask
            _styleMask = newValue
            #if canImport(AppKit)
            nativeAppKitWindow?.styleMask = Self.nativeStyleMask(from: newValue)
            #elseif os(Windows)
            if old != newValue { NSWindow.platform?.styleDidChange(in: self, from: old) }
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
            #if os(Windows)
            let wasOverContent = isTitlebarOverContent
            #endif
            _titlebarAppearsTransparent = newValue
            #if canImport(AppKit)
            nativeAppKitWindow?.titlebarAppearsTransparent = newValue
            #elseif os(Windows)
            if isTitlebarOverContent != wasOverContent { NSWindow.platform?.placeContent(of: self) }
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
            #elseif os(Windows)
            NSWindow.platform?.toolbarItemsDidChange(in: self)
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
            #elseif os(Windows)
            if changed {
                NSWindow.platform?.placeContent(of: self)
                NSWindow.platform?.toolbarItemsDidChange(in: self)
            }
            #endif
        }
    }

    /// Whether the system brings the window back the next time the app starts (`AppKit.NSWindow.isRestorable`). Windows
    /// brings none back: it is kept for the app to read.
    public var isRestorable = true

    /// The name under which the frame of the window is kept between launches (`AppKit.NSWindow.frameAutosaveName`).
    public private(set) var frameAutosaveName: FrameAutosaveName = ""

    /// Keeps the frame of the window under `name`, or no longer keeps it when `name` is empty
    /// (`AppKit.NSWindow.setFrameAutosaveName(_:)`).
    @discardableResult
    public func setFrameAutosaveName(_ name: FrameAutosaveName) -> Bool {
        frameAutosaveName = name
        return true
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
            #elseif os(Windows)
            if changed {
                newValue?.window = self
                // As in AppKit, a toolbar that goes into a window takes the items its delegate gives first.
                if let newValue, newValue.items.isEmpty, let delegate = newValue.delegate {
                    for (index, id) in delegate.toolbarDefaultItemIdentifiers(newValue).enumerated() {
                        newValue.insertItem(withItemIdentifier: id, at: index)
                    }
                }
                NSWindow.platform?.placeContent(of: self)
                NSWindow.platform?.toolbarItemsDidChange(in: self)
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
        #elseif os(Windows)
        // The part under the title bar and the toolbar; the views of Windows go down from the top.
        if let top = NSWindow.platform?.titlebarHeight(of: self), top > 0 {
            return NSRect(x: 0, y: top, width: frame.size.width, height: max(0, frame.size.height - top))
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

    #if os(Windows)
    /// What the system the window runs on keeps for it (on Windows its `HWND` and the rest, in `Win32WindowState`).
    /// The window does not know what it is.
    package var platformState: AnyObject?
    /// Whether it is the window of a popover: no frame, and see-through but for the bubble.
    package var isPopoverWindow = false
    /// Whether it is a non-activating popup panel (e.g. text suggestions): never steals focus from its owner.
    package var isNonActivatingPanel = false

    /// The look the window asked for, or `nil` to follow the one of Windows.
    public var appearance: NSAppearance? {
        didSet {
            guard appearance != oldValue else { return }
            backend?.appearanceDidChange()
            // On the Mac the views hear of a new effective look by themselves; in Windows the change is
            // announced here, so the hosted views take the scheme again and draw themselves anew.
            contentView?.viewDidChangeEffectiveAppearance()
            NSWindow.platform?.toolbarAppearanceDidChange(in: self)
        }
    }

    /// Whether the content goes on under the title bar, which then is only its buttons: a window with a full size
    /// content view and a transparent title bar, as in AppKit.
    package var isTitlebarOverContent: Bool { _styleMask.contains(.fullSizeContentView) && _titlebarAppearsTransparent }
    #endif

    #if canImport(Darwin)
    public private(set) var macBridge: MacWindowBridge?
    #endif

    #if canImport(AppKit)
    /// Underlying native `AppKit.NSWindow` when hosting a native `AppKit.NSView` (e.g. `NSHostingView`) on macOS.
    public internal(set) var nativeAppKitWindow: AppKit.NSWindow?
    #endif

    /// Optional backend that receives the surface operations. When set, the window does not touch any native window.
    package var backend: WindowBackend?

    #if os(Windows)
    /// Whether the window is, or will be, one of the system: it has no backend yet, or the one of the system. Only the
    /// headless backend of the tests says no.
    package var usesNativeSurface: Bool { backend?.hostsNativeWindow ?? true }
    #endif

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
            #if os(Windows)
            let isUnderTitlebar = reservesTitlebar
            #else
            let isUnderTitlebar = styleMask.contains(.fullSizeContentView)
            #endif
            #if os(Windows)
            let popoverFrame = NSWindow.platform?.popoverContentFrame(of: self)
            #else
            let popoverFrame: NSRect? = nil
            #endif
            if let popoverFrame {
                contentView?.frame = popoverFrame
            } else if isUnderTitlebar {
                #if os(Windows)
                let titlebarOffset: Double = NSWindow.platform?.reservedTopHeight(of: self) ?? 38.0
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
    package var reservesTitlebar: Bool {
        #if os(Windows)
        if usesNativeSurface { return (NSWindow.platform?.hasOwnTitlebar(self) ?? false) && !isTitlebarOverContent }
        #endif
        return styleMask.contains(.fullSizeContentView)
    }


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
        #if os(Windows)
        // Deferred, as on the Mac, the one who asks makes the window once it has set what it is: a panel that
        // does not activate is one before it has a window, or it would have the one of a plain window.
        // A panel that does not activate, as in AppKit, never takes the keyboard from the window under it.
        if self is NSPanel, styleMask.contains(.nonactivatingPanel) {
            isNonActivatingPanel = true
            minSize = .zero
        }
        if !flag { NSWindow.platform?.makeNativeWindow(for: self) }
        #endif
    }

    #if os(Windows)
    /// The window of a popover: no frame, see-through but for the bubble it draws, and out of the taskbar.
    package init(popoverContentRect contentRect: NSRect) {
        self._frame = contentRect
        self._styleMask = .borderless
        self.backingType = .buffered
        super.init()
        self.isPopoverWindow = true
        NSApplication.shared.windows.append(self)
        NSWindow.platform?.makeNativeWindow(for: self)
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
        #if os(Windows)
        NSWindow.platform?.ensureNativeWindow(for: self)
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
        #if os(Windows)
        // No HWND could be made: the window still says it changed, as it did before.
        NotificationCenter.default.post(name: NSWindow.didChangeOcclusionStateNotification, object: self)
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
        #if os(Windows)
        backend?.orderOut()
        NotificationCenter.default.post(name: NSWindow.didChangeOcclusionStateNotification, object: self)
        #endif
    }

    open func miniaturize(_ sender: Any?) {
        #if os(Windows)
        NSWindow.platform?.ensureNativeWindow(for: self)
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
        #endif
    }

    open func zoom(_ sender: Any?) {
        #if os(Windows)
        NSWindow.platform?.ensureNativeWindow(for: self)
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
        #endif
    }

    open func close() {
        #if !canImport(AppKit)
        let closing = Notification(name: NSWindow.willCloseNotification, object: self)
        pendingDelegate?.windowWillClose(closing)
        NotificationCenter.default.post(closing)
        // The document of the window closes with its last window, as in AppKit.
        if let controller = windowController, let document = controller.document as? NSDocument {
            document.windowControllerDidClose(controller)
        }
        #endif
        self.orderOut(nil)
        if let backend {
            backend.close()
            self.backend = nil
            if !backend.hostsNativeWindow {
                NSApplication.shared.windows.removeAll { $0 === self }
                return
            }
        } else {
            #if os(Windows)
            // A window that never made its HWND still lets go of what it has.
            NSWindow.platform?.windowWillClose(self)
            self.renderTarget = nil
            #endif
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
        if contentView != nil {
            contentView = nil
        }
        NSApplication.shared.windows.removeAll { $0 === self }
    }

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
        #endif
    }

    /// Requests that the native backend begin dragging this window from the current mouse-down event.
    @_spi(NativeWindowDrag)
    public func requestNativeWindowDrag() {
        nativeWindowDragRequested = true
    }

    /// Moves the window with the pointer from the press of `event` (`AppKit.NSWindow.performDrag(with:)`).
    public func performDrag(with event: NSEvent) {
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
        #if os(Windows)
        if usesNativeSurface {
            NSWindow.platform?.placeContent(of: self)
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
        #endif
    }

    /// Evaluates the hit-test result for custom chrome arbitration using window client coordinates.
    open func hitTest(clientPoint: NSPoint) -> NSWindowHitTestResult {
        let isMaximized = backend?.isZoomed ?? false

        #if os(Windows)
        let titlebar = usesNativeSurface ? NSWindow.platform?.titlebarHitMetrics(of: self) : nil
        let barHeight = titlebar?.height ?? 38.0
        let btnLeft = titlebar?.buttonLeft ?? 14.0
        let btnTop = titlebar?.buttonTop ?? 12.0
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
        let outer = NSApplication.shared.currentEvent
        NSApplication.shared.currentEvent = event
        defer { NSApplication.shared.currentEvent = outer }
        #if os(Windows)
        // The monitors of the app may take the event for itself before any view hears of it.
        event.window = self
        if NSEvent.throughLocalMonitors(event) == nil { return }
        // The items of the toolbar take the events over them; the content, the others.
        guard let contentView = NSWindow.platform?.toolbarTarget(of: self, for: event) ?? self.contentView else { return }
        #else
        guard let contentView else { return }
        #endif
        #if os(Windows)
        // A click with Control asks the view under it for its menu, as in AppKit; without one it is a click.
        if event.type == .leftMouseDown, event.modifierFlags.contains(.control),
           showContextMenu(for: event, root: contentView) {
            return
        }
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
            charactersIgnoringModifiers: event.charactersIgnoringModifiers,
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

}

#if os(Windows)
// What the rest of AtomicKit asks of a window on Windows. These are the doors that W3 (K1c) puts behind the surface
// of the window, so that no file but this one and NSWindow+Win32.swift touches its HWND.
extension NSWindow {
    /// The look the window shows: the one it asked for, or else the one of the application
    /// (`AppKit.NSWindow.effectiveAppearance`).
    public var effectiveAppearance: NSAppearance { appearance ?? NSApplication.shared.effectiveAppearance }

    /// Whether the window shows the dark look.
    package var isDark: Bool { effectiveAppearance.name == .darkAqua }

    /// The application changed its look: the window takes it and draws itself again.
    func applicationAppearanceDidChange() {
        guard let backend, backend.hostsNativeWindow else { return }
        contentView?.viewDidChangeEffectiveAppearance()
        NSWindow.platform?.toolbarAppearanceDidChange(in: self)
        backend.appearanceDidChange()
    }

    /// A view of the window asked to be drawn again.
    func setNeedsDisplayForContent() {
        backend?.setNeedsDisplay()
    }

    /// Applies the opacity to the native window: a value under 1 turns it into a layered window, so that Windows fades
    /// it with everything it shows, and 1 takes the style away again.
    func applyWindowAlpha() {
        backend?.setAlpha(pendingAlphaValue)
    }

}
#endif
