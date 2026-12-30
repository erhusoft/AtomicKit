import Foundation
#if canImport(AppKit)
import AppKit
#endif


// MARK: - Pending members of NSMenuItem

extension NSMenuItem {
    /// Las teclas modificadoras que acompañan al equivalente de teclado
    /// (`AppKit.NSMenuItem.keyEquivalentModifierMask`).
    ///
    /// Implementado de verdad: guarda y devuelve la máscara, con el valor por defecto
    /// de AppKit (`.command`).
    public var keyEquivalentModifierMask: NSEventModifierFlags {
        get { keyEquivalentModifierMaskStorage }
        set { keyEquivalentModifierMaskStorage = newValue }
    }

    /// The user-interface identifier associated with this menu item (`AppKit.NSMenuItem.identifier`).
    public var identifier: (any NSUserInterfaceItemIdentification)? {
        get { pendingIdentifier }
        set { pendingIdentifier = newValue }
    }
}

#if !canImport(AppKit)
extension NSMenuItem {
    /// The application object represented by the item (`AppKit.NSMenuItem.representedObject`).
    public var representedObject: Any? {
        get { pendingRepresentedObject }
        set { pendingRepresentedObject = newValue }
    }
}
#endif
