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

    public var hidesOnDeactivate: Bool = true {
        didSet { syncNativePanelProperties() }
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
        if let backend {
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
        if let backend {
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
    @discardableResult
    public func ensureNativePanel() -> AppKit.NSPanel {
        if let nativePanel {
            syncNativePanelProperties()
            return nativePanel
        }
        var nativeMask: AppKit.NSWindow.StyleMask = []
        if styleMask.contains(.titled) { nativeMask.insert(.titled) }
        if styleMask.contains(.closable) { nativeMask.insert(.closable) }
        if styleMask.contains(.miniaturizable) { nativeMask.insert(.miniaturizable) }
        if styleMask.contains(.resizable) { nativeMask.insert(.resizable) }
        if styleMask.contains(.utilityWindow) { nativeMask.insert(.utilityWindow) }
        if styleMask.contains(.docModalWindow) { nativeMask.insert(.docModalWindow) }
        if styleMask.contains(.nonactivatingPanel) { nativeMask.insert(.nonactivatingPanel) }
        if styleMask.contains(.hudWindow) { nativeMask.insert(.hudWindow) }
        if styleMask.contains(.fullSizeContentView) { nativeMask.insert(.fullSizeContentView) }

        let nativeBacking: AppKit.NSWindow.BackingStoreType
        switch backingType {
        case .retained: nativeBacking = .buffered
        case .nonretained: nativeBacking = .buffered
        case .buffered: nativeBacking = .buffered
        }

        let rect = AppKit.NSRect(
            x: frame.origin.x,
            y: frame.origin.y,
            width: frame.size.width,
            height: frame.size.height
        )
        let panel = AppKit.NSPanel(
            contentRect: rect,
            styleMask: nativeMask,
            backing: nativeBacking,
            defer: false
        )
        self.nativePanel = panel
        syncNativePanelProperties()
        return panel
    }
    #endif
}
