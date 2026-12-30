import Testing
import AtomicKitPortable

/// The kinds of items a menu has and what they show, with the names of AppKit.
@MainActor @Suite struct MenuItemKindsTests {
    @Test func separatorsAndSectionHeadersAreNotChosen() {
        let separator = AtomicKitPortable.NSMenuItem.separator()
        #expect(separator.isSeparatorItem && !separator.isSectionHeader && !separator.isEnabled)
        let header = AtomicKitPortable.NSMenuItem.sectionHeader(title: "Recent")
        #expect(header.isSectionHeader && !header.isSeparatorItem && !header.isEnabled && header.title == "Recent")
        let plain = AtomicKitPortable.NSMenuItem(title: "Open")
        #expect(!plain.isSeparatorItem && !plain.isSectionHeader && plain.isEnabled)
    }

    @Test func anItemKeepsItsStateAndSubtitle() {
        let item = AtomicKitPortable.NSMenuItem(title: "Wrap")
        #expect(item.state == .off && item.subtitle == nil)
        item.state = .mixed
        item.subtitle = "Some lines"
        #expect(item.state == .mixed && item.subtitle == "Some lines")
    }

    @Test func aMenuTakesItsItemsWidthAndFont() {
        let menu = AtomicKitPortable.NSMenu(title: "")
        menu.items = [AtomicKitPortable.NSMenuItem(title: "One"), .separator(), AtomicKitPortable.NSMenuItem(title: "Two")]
        #expect(menu.items.map(\.title) == ["One", "", "Two"])
        menu.minimumWidth = 120
        menu.font = .systemFont(ofSize: 11)
        #expect(menu.minimumWidth == 120 && menu.font.pointSize == 11)
    }
}
