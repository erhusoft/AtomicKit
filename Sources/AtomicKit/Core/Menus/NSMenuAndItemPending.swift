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

    /// El nombre que distingue este elemento como pieza de la interfaz
    /// (`AppKit.NSMenuItem.identifier`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; ninguna pieza lo consulta
    ///   todavía.
    public var identifier: (any NSUserInterfaceItemIdentification)? {
        get { AtomicKitPending.note("NSMenuItem.identifier"); return pendingIdentifier }
        set {
            AtomicKitPending.note("NSMenuItem.identifier")
            pendingIdentifier = newValue
        }
    }
}

#if !canImport(AppKit)
extension NSMenuItem {
    /// The application object represented by the item.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    public var representedObject: Any? {
        get {
            AtomicKitPending.note("NSMenuItem.representedObject")
            return pendingRepresentedObject
        }
        set {
            AtomicKitPending.note("NSMenuItem.representedObject")
            pendingRepresentedObject = newValue
        }
    }
}
#endif
