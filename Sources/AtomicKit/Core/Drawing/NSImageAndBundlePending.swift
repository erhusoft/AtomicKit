import Foundation

// MARK: - Pending members of NSImage

extension NSImage {
    /// Los datos TIFF de la imagen (`AppKit.NSImage.tiffRepresentation`).
    ///
    /// - Note: Pending in AtomicKit: devuelve `nil` siempre; no codifica a TIFF
    ///   todavía.
    public var tiffRepresentation: Data? {
        AtomicKitPending.note("NSImage.tiffRepresentation")
        return nil
    }
}

#if !canImport(AppKit)
import Foundation

// MARK: - NSImageRep y Bundle

extension NSImage {
    /// El nombre de un recurso o imagen del sistema (`AppKit.NSImage.Name`).
    ///
    /// - Note: Pending in AtomicKit: el tipo existe para completar las firmas que lo
    ///   piden; ningún catálogo lo consulta todavía.
    public struct Name: Hashable, Sendable {
        /// La cadena con la que se nombra la imagen.
        public var rawValue: String

        /// Crea un nombre de imagen con la cadena dada.
        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }
}

/// Una representación de una imagen en un formato dado (`AppKit.NSImageRep`).
///
/// - Note: Pending in AtomicKit: el tipo existe para completar la firma de
///   `NSImage.addRepresentation(_:)`; no representa imágenes todavía.
open class NSImageRep {}

extension NSImage {
    /// Añade otra representación a la imagen (`AppKit.NSImage.addRepresentation(_:)`).
    ///
    /// - Note: Pending in AtomicKit: no guarda la representación todavía.
    public func addRepresentation(_ imageRep: NSImageRep) {
        AtomicKitPending.note("NSImage.addRepresentation(_:)")
    }
}

extension Bundle {
    /// La imagen con el nombre de recurso dado dentro de este paquete
    /// (`AppKit.Bundle.image(forResource:)`).
    ///
    /// - Note: Pending in AtomicKit: devuelve `nil` siempre; no busca imágenes en los
    ///   paquetes todavía.
    public func image(forResource name: NSImage.Name) -> NSImage? {
        AtomicKitPending.note("Bundle.image(forResource:)")
        return nil
    }
}
#endif
