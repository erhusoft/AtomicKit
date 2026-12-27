import Foundation

// MARK: - Pending members of NSFont

extension NSFont {
    /// La fuente monoespaciada del sistema en el tamaño y peso pedidos
    /// (`AppKit.NSFont.monospacedSystemFont(ofSize:weight:)`).
    ///
    /// - Note: Pending in AtomicKit: devuelve la fuente regular del sistema; no es
    ///   monoespaciada todavía.
    public static func monospacedSystemFont(ofSize fontSize: Double, weight: Weight) -> NSFont {
        AtomicKitPending.note("NSFont.monospacedSystemFont(ofSize:weight:)")
        return systemFont(ofSize: fontSize, weight: weight)
    }

    /// Si la fuente tiene un paso fijo entre caracteres (`AppKit.NSFont.isFixedPitch`).
    ///
    /// - Note: Pending in AtomicKit: devuelve `false` siempre.
    public var isFixedPitch: Bool {
        AtomicKitPending.note("NSFont.isFixedPitch")
        return false
    }

    /// Cuántos glifos tiene la fuente (`AppKit.NSFont.numberOfGlyphs`).
    ///
    /// - Note: Pending in AtomicKit: devuelve `0` siempre.
    public var numberOfGlyphs: Int {
        AtomicKitPending.note("NSFont.numberOfGlyphs")
        return 0
    }

    /// El nombre de la familia a la que la fuente pertenece
    /// (`AppKit.NSFont.familyName`).
    ///
    /// - Note: Pending in AtomicKit: devuelve `nil` siempre.
    public var familyName: String? {
        AtomicKitPending.note("NSFont.familyName")
        return nil
    }
}

// MARK: - Pending members of NSColor

extension NSColor {
    /// El azul de acento del sistema (`AppKit.NSColor.systemBlue`).
    public static let systemBlue = NSColor(red: 0.0, green: 0.478, blue: 1.0)

    /// El amarillo de acento del sistema (`AppKit.NSColor.systemYellow`).
    public static let systemYellow = NSColor(red: 1.0, green: 0.8, blue: 0.0)

    /// El color de los rótulos terciarios, más tenues que los secundarios
    /// (`AppKit.NSColor.tertiaryLabelColor`).
    public static let tertiaryLabelColor = NSColor(red: 0, green: 0, blue: 0, alpha: 0.25)

    /// El color de los rótulos cuaternarios, los más tenues
    /// (`AppKit.NSColor.quaternaryLabelColor`).
    public static let quaternaryLabelColor = NSColor(red: 0, green: 0, blue: 0, alpha: 0.13)

    /// El color de los enlaces de texto (`AppKit.NSColor.linkColor`).
    public static let linkColor = NSColor(red: 0.02, green: 0.36, blue: 0.9)

    /// Fija el color de relleno actual del contexto de dibujo
    /// (`AppKit.NSColor.setFill()`).
    ///
    /// - Note: Pending in AtomicKit: no fija ningún relleno todavía.
    public func setFill() {
        AtomicKitPending.note("NSColor.setFill()")
    }

    /// El nombre con el que se cataloga un color (`AppKit.NSColor.Name`).
    ///
    /// - Note: Pending in AtomicKit: el tipo existe para completar las firmas que lo
    ///   piden; ningún catálogo de colores lo consulta todavía.
    public struct Name: Hashable, Sendable {
        /// La cadena con la que se nombra el color.
        public var rawValue: String

        /// Crea un nombre de color con la cadena dada.
        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }
}
