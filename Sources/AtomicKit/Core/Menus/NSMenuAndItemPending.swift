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
