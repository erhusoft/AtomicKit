import Testing
import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
import AtomicGraphics
#if canImport(AppKit)
import AppKit
#endif

@MainActor
private final class TestToolbarDelegate: AtomicKitPortable.NSToolbarDelegate {
    var defaultIDs: [AtomicKitPortable.NSToolbarItem.Identifier]
    var views: [String: AnyObject] = [:]

    init(defaultIDs: [AtomicKitPortable.NSToolbarItem.Identifier] = []) {
        self.defaultIDs = defaultIDs
    }

    func toolbar(
        _ toolbar: AtomicKitPortable.NSToolbar,
        itemForItemIdentifier itemIdentifier: AtomicKitPortable.NSToolbarItem.Identifier,
        willBeInsertedIntoToolbar flag: Bool
    ) -> AtomicKitPortable.NSToolbarItem? {
        let item = AtomicKitPortable.NSToolbarItem(itemIdentifier: itemIdentifier)
        item.label = itemIdentifier.rawValue
        item.view = views[itemIdentifier.rawValue]
        return item
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: AtomicKitPortable.NSToolbar) -> [AtomicKitPortable.NSToolbarItem.Identifier] {
        defaultIDs
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: AtomicKitPortable.NSToolbar) -> [AtomicKitPortable.NSToolbarItem.Identifier] {
        defaultIDs
    }
}

@MainActor
@Suite("ToolbarAndPanel", .serialized)
struct ToolbarAndPanelTests {
    @Test
    func headlessToolbarPopulatesInsertsAndRemovesItems() {
        let window = AtomicKitPortable.NSWindow(
            contentRect: AtomicGraphics.CGRect(x: 0, y: 0, width: 480, height: 320),
            styleMask: [.titled, .closable, .resizable]
        )
        let backend = AtomicKitPortable.HeadlessWindowBackend()
        window.backend = backend
        defer { window.close() }

        let leadingID = AtomicKitPortable.NSToolbarItem.Identifier("leading")
        let trailingID = AtomicKitPortable.NSToolbarItem.Identifier("trailing")
        let delegate = TestToolbarDelegate(defaultIDs: [leadingID, .flexibleSpace, trailingID])
        let leadingView = AtomicKitPortable.NSView(frame: AtomicGraphics.CGRect(x: 0, y: 0, width: 32, height: 24))
        delegate.views[leadingID.rawValue] = leadingView

        let toolbar = AtomicKitPortable.NSToolbar(identifier: "test.headless.toolbar", headless: true)
        toolbar.delegate = delegate
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = false

        #expect(!toolbar.isAttached(to: window))
        toolbar.attach(to: window)
        #expect(toolbar.isAttached(to: window))
        #expect(toolbar.items.map(\.itemIdentifier) == [leadingID, .flexibleSpace, trailingID])
        #expect(toolbar.items.first?.view === leadingView)

        toolbar.removeItem(at: 0)
        #expect(toolbar.items.map(\.itemIdentifier) == [.flexibleSpace, trailingID])

        let centerID = AtomicKitPortable.NSToolbarItem.Identifier("center")
        toolbar.insertItem(withItemIdentifier: centerID, at: 1)
        #expect(toolbar.items.map(\.itemIdentifier) == [.flexibleSpace, centerID, trailingID])

        toolbar.detach(from: window)
        #expect(!toolbar.isAttached(to: window))
    }

    @Test
    func headlessPanelTracksFloatingStateAndLifecycle() {
        let panel = AtomicKitPortable.NSPanel(
            contentRect: AtomicGraphics.CGRect(x: 50, y: 50, width: 300, height: 240),
            styleMask: [.titled, .closable, .resizable, .utilityWindow]
        )
        let backend = AtomicKitPortable.HeadlessWindowBackend()
        panel.backend = backend

        panel.title = "Inspector"
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = true
        panel.hidesOnDeactivate = true
        panel.worksWhenModal = true

        #expect(panel.styleMask.contains(.utilityWindow))
        #expect(panel.isFloatingPanel)
        #expect(panel.becomesKeyOnlyIfNeeded)
        #expect(panel.hidesOnDeactivate)
        #expect(panel.worksWhenModal)

        panel.orderFront(nil)
        #expect(panel.isVisible)
        #expect(!panel.isKeyWindow)
        #expect(backend.operations == [.present])

        panel.orderOut(nil)
        #expect(!panel.isVisible)

        panel.close()
        #expect(backend.operations == [.present, .close])
    }

    #if canImport(AppKit)
    @Test
    func macNativeToolbarBridgeAttachesAndSyncsItems() throws {
        let nativeWindow = AppKit.NSWindow(
            contentRect: AppKit.NSRect(x: 0, y: 0, width: 480, height: 320),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: true
        )
        nativeWindow.isReleasedWhenClosed = false
        defer { nativeWindow.close() }

        let id0 = AtomicKitPortable.NSToolbarItem.Identifier("atomic.test.0")
        let id1 = AtomicKitPortable.NSToolbarItem.Identifier("atomic.test.1")
        let delegate = TestToolbarDelegate(defaultIDs: [id0, .flexibleSpace, id1])
        let customView = AppKit.NSView(frame: AppKit.NSRect(x: 0, y: 0, width: 80, height: 24))
        delegate.views[id1.rawValue] = customView

        let toolbar = AtomicKitPortable.NSToolbar(identifier: "atomic.test.native.\(UUID().uuidString)")
        toolbar.delegate = delegate
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = false

        #expect(!toolbar.isAttached(toNativeWindow: nativeWindow))
        toolbar.attach(toNativeWindow: nativeWindow)
        #expect(toolbar.isAttached(toNativeWindow: nativeWindow))

        while !toolbar.items.isEmpty { toolbar.removeItem(at: 0) }
        toolbar.insertItem(withItemIdentifier: id0, at: 0)
        toolbar.insertItem(withItemIdentifier: .flexibleSpace, at: 1)
        toolbar.insertItem(withItemIdentifier: id1, at: 2)

        let nativeToolbar = try #require(nativeWindow.toolbar)
        #expect(nativeToolbar.displayMode == .iconOnly)
        #expect(nativeToolbar.allowsUserCustomization == false)
        #expect(nativeToolbar.items.map(\.itemIdentifier.rawValue) == [
            "atomic.test.0",
            AppKit.NSToolbarItem.Identifier.flexibleSpace.rawValue,
            "atomic.test.1"
        ])
        #expect(nativeToolbar.items.last?.view === customView)

        toolbar.detach(fromNativeWindow: nativeWindow)
        #expect(nativeWindow.toolbar == nil)
        #expect(!toolbar.isAttached(toNativeWindow: nativeWindow))
    }

    @Test
    func macNativePanelBridgeConfiguresProperties() {
        let panel = AtomicKitPortable.NSPanel(
            contentRect: AtomicGraphics.CGRect(x: 100, y: 100, width: 320, height: 240),
            styleMask: [.titled, .closable, .resizable, .utilityWindow]
        )
        panel.title = "Tools"
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = true
        panel.worksWhenModal = true
        panel.isReleasedWhenClosed = false

        let native = panel.ensureNativePanel()
        #expect(native.title == "Tools")
        #expect(native.isFloatingPanel)
        #expect(native.hidesOnDeactivate)
        #expect(native.worksWhenModal)
        #expect(native.styleMask.contains(.utilityWindow))

        panel.close()
        #expect(panel.nativePanel == nil)
    }
    #endif
}
