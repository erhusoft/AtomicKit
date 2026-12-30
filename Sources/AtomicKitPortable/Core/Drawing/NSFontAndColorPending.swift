import Foundation
#if canImport(AppKit)
import AppKit
#endif

// MARK: - NSFont metrics and monospaced font

extension NSFont {
    /// Returns the monospaced system font at `fontSize` and `weight` (`AppKit.NSFont.monospacedSystemFont(ofSize:weight:)`).
    public static func monospacedSystemFont(ofSize fontSize: Double, weight: Weight) -> NSFont {
        let isBold = weight.rawValue >= Weight.bold.rawValue
        #if canImport(AppKit)
        return NSFont(name: "Menlo", size: fontSize, weight: weight, isBold: isBold)
        #else
        return NSFont(name: "Consolas", size: fontSize, weight: weight, isBold: isBold)
        #endif
    }

    /// Whether the font has fixed-width glyphs (`AppKit.NSFont.isFixedPitch`).
    public var isFixedPitch: Bool {
        #if canImport(AppKit)
        return nativeFont.isFixedPitch
        #else
        let lower = fontName.lowercased()
        return lower.contains("mono") || lower.contains("consolas") || lower.contains("courier")
            || lower.contains("menlo") || lower.contains("monaco") || lower.contains("cascadia")
            || lower.contains("fira code") || lower.contains("jetbrains")
        #endif
    }

    /// The number of glyphs in the font (`AppKit.NSFont.numberOfGlyphs`).
    public var numberOfGlyphs: Int {
        #if canImport(AppKit)
        return nativeFont.numberOfGlyphs
        #else
        return 0
        #endif
    }

    /// The font family name (`AppKit.NSFont.familyName`).
    public var familyName: String? {
        #if canImport(AppKit)
        return nativeFont.familyName ?? fontName
        #else
        return fontName
        #endif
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

    /// Sets the current fill color in the active graphics context (`AppKit.NSColor.setFill()`).
    public func setFill() {
        #if canImport(AppKit)
        AppKit.NSColor(red: redComponent, green: greenComponent, blue: blueComponent, alpha: alphaComponent).setFill()
        #endif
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
