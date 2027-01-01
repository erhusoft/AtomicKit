import Testing
import Foundation
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif

/// Las piezas de AppKit que AtomicKit implementa de verdad dentro de los cascarones.
@Suite struct PendingImplementedTests {
    /// `NSMenu.removeItem(_:)` saca el elemento del menú y deja los demás.
    @Test func removeItemRemovesOnlyTheGivenItem() {
        let menu = NSMenu(title: "prueba")
        let first = NSMenuItem(title: "uno", action: nil, keyEquivalent: "")
        let second = NSMenuItem(title: "dos", action: nil, keyEquivalent: "")
        menu.addItem(first)
        menu.addItem(second)
        menu.removeItem(first)
        #expect(menu.items.count == 1)
        #expect(menu.items.first === second)
    }

    /// `NSCursor.push()` guarda el cursor actual y `NSCursor.pop()` lo devuelve.
    @MainActor @Test func cursorPushAndPopRestoreTheCursor() {
        NSCursor.isHeadless = true
        let original = NSCursor.current
        let iBeam = NSCursor.iBeam
        iBeam.set()
        #expect(NSCursor.current === iBeam)
        iBeam.push()
        NSCursor.arrow.set()
        #expect(NSCursor.current === NSCursor.arrow)
        NSCursor.pop()
        #expect(NSCursor.current === iBeam)
        original.set()
        NSCursor.pop()
        #expect(NSCursor.current === original)
    }

    /// `NSMenuItem.keyEquivalentModifierMask` guarda y devuelve la máscara, con
    /// `.command` por defecto.
    @Test func menuItemModifierMaskDefaultsToCommandAndStores() {
        let item = NSMenuItem(title: "cosa", action: nil, keyEquivalent: "c")
        #expect(item.keyEquivalentModifierMask == .command)
        item.keyEquivalentModifierMask = [.command, .shift]
        #expect(item.keyEquivalentModifierMask == [.command, .shift])
    }
}
