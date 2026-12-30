#if !canImport(AppKit)
import Testing
import AtomicKitPortable

/// A key that is the key equivalent of an item runs it, from the menu or the ones under it, as in AppKit.
@MainActor @Suite struct MenuKeyEquivalentTests {
    private func key(_ characters: String, _ flags: NSEventModifierFlags) -> NSEvent {
        NSEvent(type: .keyDown, location: NSPoint(x: 0, y: 0), modifierFlags: flags, characters: characters,
                charactersIgnoringModifiers: characters)
    }

    @Test func theKeyAndItsModifiersRunTheItem() {
        var ran: [String] = []
        let open = NSMenuItem(title: "Open", action: { ran.append("open") }, keyEquivalent: "o")
        let save = NSMenuItem(title: "Save As", action: { ran.append("save as") }, keyEquivalent: "s")
        save.keyEquivalentModifierMask = [.command, .shift]
        let file = NSMenu(title: "File")
        file.items = [open, save]
        let bar = NSMenu(title: "")
        let item = NSMenuItem(title: "File")
        item.submenu = file
        bar.items = [item]
        #expect(bar.performKeyEquivalent(with: key("o", .command)))
        #expect(!bar.performKeyEquivalent(with: key("o", [.command, .shift])))
        #expect(bar.performKeyEquivalent(with: key("S", [.command, .shift])))
        #expect(!bar.performKeyEquivalent(with: key("s", .command)))
        #expect(ran == ["open", "save as"])
    }

    @Test func aDisabledItemLeavesTheKey() {
        let menu = NSMenu(title: "")
        menu.autoenablesItems = false
        let item = NSMenuItem(title: "Print", action: {}, keyEquivalent: "p")
        item.isEnabled = false
        menu.items = [item]
        #expect(!menu.performKeyEquivalent(with: key("p", .command)))
    }

    @Test func theDelegateFillsTheMenuBeforeTheKeyIsLookedFor() {
        final class Filler: NSMenuDelegate {
            var ran = false
            func menuNeedsUpdate(_ menu: NSMenu) {
                menu.items = [NSMenuItem(title: "Run", action: { [unowned self] in ran = true }, keyEquivalent: "r")]
            }
        }
        let filler = Filler()
        let menu = NSMenu(title: "")
        menu.delegate = filler
        #expect(menu.performKeyEquivalent(with: key("r", .command)))
        #expect(filler.ran)
    }
}
#endif
