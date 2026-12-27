#if !canImport(AppKit)
import Foundation

/// Las características tipográficas que una fuente puede tener
/// (`AppKit.NSFontTraitMask`).
///
/// - Note: Pending in AtomicKit: la máscara existe para completar la firma de
///   `NSFontManager.font(withFamily:traits:weight:size:)`; sus casos individuales no
///   están declarados todavía.
public struct NSFontTraitMask: OptionSet, Sendable {
    /// El valor crudo de la máscara.
    public var rawValue: Int

    /// Crea una máscara con el valor crudo dado.
    public init(rawValue: Int) {
        self.rawValue = rawValue
    }
}

/// El catálogo de fuentes del sistema y sus familias
/// (`AppKit.NSFontManager`).
///
/// - Note: Pending in AtomicKit: el tipo existe; no enum ni crea fuentes de verdad
///   todavía.
public final class NSFontManager: Sendable {
    /// El gestor de fuentes compartido (`AppKit.NSFontManager.shared`).
    public static let shared = NSFontManager()

    /// Las familias de fuentes disponibles en el sistema
    /// (`AppKit.NSFontManager.availableFontFamilies`).
    ///
    /// - Note: Pending in AtomicKit: devuelve una lista vacía; no enum fuentes todavía.
    public var availableFontFamilies: [String] {
        AtomicKitPending.note("NSFontManager.availableFontFamilies")
        return []
    }

    /// Devuelve la fuente de la familia, características, peso y tamaño pedidos
    /// (`AppKit.NSFontManager.font(withFamily:traits:weight:size:)`).
    ///
    /// - Note: Pending in AtomicKit: devuelve `nil` siempre; no busca fuentes todavía.
    public func font(
        withFamily family: String,
        traits traitsMask: NSFontTraitMask,
        weight: Int,
        size: Double
    ) -> NSFont? {
        AtomicKitPending.note("NSFontManager.font(withFamily:traits:weight:size:)")
        return nil
    }

    /// Crea el gestor (`AppKit.NSFontManager.init()`).
    private init() {}
}
#endif
