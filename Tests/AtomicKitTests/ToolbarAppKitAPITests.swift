#if !canImport(AppKit)
import Testing
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif

/// The toolbar of a window works through the API of AppKit: it takes its default items when it goes into the window,
/// its separators follow a split view, and the bars under it are titlebar accessories.
@MainActor @Suite(.serialized) struct ToolbarAppKitAPITests {
    private func headlessWindow() -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300), styleMask: [.titled])
        window.backend = HeadlessWindowBackend()
        return window
    }

    @MainActor private final class Items: NSToolbarDelegate {
        func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
                     willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
            NSToolbarItem(itemIdentifier: itemIdentifier)
        }

        func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
            [NSToolbarItem.Identifier("a"), .flexibleSpace, NSToolbarItem.Identifier("b")]
        }
    }

    @Test func aToolbarThatGoesIntoAWindowTakesItsDefaultItems() {
        let window = headlessWindow()
        defer { window.close() }
        let items = Items()
        let toolbar = NSToolbar(identifier: "test")
        toolbar.delegate = items
        window.toolbar = toolbar
        #expect(toolbar.items.map(\.itemIdentifier.rawValue) == ["a", NSToolbarItem.Identifier.flexibleSpace.rawValue, "b"])
        window.toolbar = nil
        window.toolbar = toolbar
        #expect(toolbar.items.count == 3)
    }

    @Test func theDividersOfASplitViewAreWhereTheyWerePut() {
        let split = NSSplitView(frame: NSRect(x: 0, y: 0, width: 800, height: 10))
        split.isVertical = true
        for _ in 0..<3 { split.addSubview(NSView(frame: .zero)) }
        split.setPosition(220, ofDividerAt: 0)
        #expect(split.dividersInWindow == [220])
        split.setPosition(500, ofDividerAt: 1)
        #expect(split.dividersInWindow == [220, 500])
        let separator = NSTrackingSeparatorToolbarItem(identifier: NSToolbarItem.Identifier("s"), splitView: split, dividerIndex: 1)
        #expect(separator.splitView === split)
    }

    @Test func theBarsUnderTheToolbarAreItsAccessoriesAtTheBottom() {
        let window = headlessWindow()
        defer { window.close() }
        let one = NSTitlebarAccessoryViewController(), two = NSTitlebarAccessoryViewController()
        let beside = NSTitlebarAccessoryViewController()
        one.view = NSView(frame: NSRect(x: 0, y: 0, width: 10, height: 28))
        two.view = NSView(frame: NSRect(x: 0, y: 0, width: 10, height: 30))
        beside.view = NSView(frame: .zero)
        beside.layoutAttribute = .trailing
        window.addTitlebarAccessoryViewController(two)
        window.insertTitlebarAccessoryViewController(one, at: 0)
        window.addTitlebarAccessoryViewController(beside)
        #expect(window.titlebarAccessoryViewControllers.map(ObjectIdentifier.init) == [one, two, beside].map(ObjectIdentifier.init))
        #expect(window.bottomTitlebarAccessoryViews.map(ObjectIdentifier.init) == [one.view, two.view].map(ObjectIdentifier.init))
        two.isHidden = true
        #expect(window.bottomTitlebarAccessoryViews.map(ObjectIdentifier.init) == [ObjectIdentifier(one.view)])
        window.removeTitlebarAccessoryViewController(at: 0)
        #expect(window.titlebarAccessoryViewControllers.count == 2)
        #expect(window.bottomTitlebarAccessoryViews.isEmpty)
    }
}
#endif
