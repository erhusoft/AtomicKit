import Foundation
#if canImport(AppKit)
import AppKit
#endif

/// A specialized window that serves an auxiliary function in an application (`AppKit.NSPanel`).
///
/// When `backend` is set (such as `HeadlessWindowBackend`), all operations stay purely in-memory
/// without touching native AppKit windows. On macOS without an explicit backend, `NSPanel` can
/// back itself with a native `AppKit.NSPanel`.
open class NSPanel: NSWindow {
    public var isFloatingPanel: Bool = false {
        didSet { syncNativePanelProperties() }
    }

    public var becomesKeyOnlyIfNeeded: Bool = false {
        didSet { syncNativePanelProperties() }
    }

    public override var hidesOnDeactivate: Bool {
        get { super.hidesOnDeactivate }
        set {
            super.hidesOnDeactivate = newValue
            syncNativePanelProperties()
        }
    }

    public var worksWhenModal: Bool = false {
        didSet { syncNativePanelProperties() }
    }

    #if canImport(AppKit)
    public private(set) var nativePanel: AppKit.NSPanel?
    #endif

    public override init(
        contentRect: NSRect,
        styleMask: NSWindowStyleMask = [.titled, .closable, .resizable, .utilityWindow],
        backing: NSBackingStoreType = .buffered,
        defer flag: Bool = false
    ) {
        super.init(contentRect: contentRect, styleMask: styleMask, backing: backing, defer: flag)
    }

    /// Brings the panel to the front without necessarily making it the key window.
    open func orderFront(_ sender: Any?) {
        self.isVisible = true
        // Only a backend that is not the window of the system takes the place of the native panel. On Windows the
        // native panel does nothing here, as it did before the window had a backend there.
        if let backend, !backend.hostsNativeWindow {
            backend.present()
            return
        }
        #if canImport(AppKit)
        ensureNativePanel().orderFront(sender)
        #endif
    }

    open override func makeKeyAndOrderFront(_ sender: Any?) {
        self.isVisible = true
        makeKey()
        if let backend, !backend.hostsNativeWindow {
            backend.present()
            return
        }
        #if canImport(AppKit)
        ensureNativePanel().makeKeyAndOrderFront(sender)
        #else
        super.makeKeyAndOrderFront(sender)
        #endif
    }

    open override func orderOut(_ sender: Any?) {
        #if canImport(AppKit)
        if backend == nil {
            nativePanel?.orderOut(sender)
        }
        #endif
        super.orderOut(sender)
    }

    open override func close() {
        #if canImport(AppKit)
        if backend == nil {
            nativePanel?.close()
            nativePanel = nil
        }
        #endif
        super.close()
    }

    private func syncNativePanelProperties() {
        #if canImport(AppKit)
        guard let panel = nativePanel else { return }
        panel.title = title
        panel.isFloatingPanel = isFloatingPanel
        panel.becomesKeyOnlyIfNeeded = becomesKeyOnlyIfNeeded
        panel.hidesOnDeactivate = hidesOnDeactivate
        panel.worksWhenModal = worksWhenModal
        panel.isReleasedWhenClosed = isReleasedWhenClosed
        #endif
    }

    #if canImport(AppKit)
    open override func ensureNativeAppKitWindow() -> AppKit.NSWindow {
        ensureNativePanel()
    }

    @discardableResult
    public func ensureNativePanel() -> AppKit.NSPanel {
        if let nativePanel {
            syncNativePanelProperties()
            return nativePanel
        }
        let savedTitle = title
        let savedReleased = isReleasedWhenClosed
        let rect = AppKit.NSRect(
            x: frame.origin.x,
            y: frame.origin.y,
            width: frame.size.width,
            height: frame.size.height
        )
        let panel = AppKit.NSPanel(
            contentRect: rect,
            styleMask: Self.nativeStyleMask(from: styleMask),
            backing: .buffered,
            defer: false
        )
        panel.title = savedTitle
        panel.isReleasedWhenClosed = savedReleased
        self.nativePanel = panel
        self.nativeAppKitWindow = panel
        syncNativePanelProperties()
        return panel
    }
    #endif
}
