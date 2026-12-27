#if !canImport(AppKit)
import Foundation

/// Los formatos con los que una representación de imagen se puede guardar
/// (`AppKit.NSBitmapImageRep.FileType`). Sus casos guardan los valores de AppKit.
public enum NSBitmapImageRepFileType: Int, Sendable {
    /// El formato TIFF.
    case tiff = 0
    /// El formato BMP.
    case bmp = 1
    /// El formato GIF.
    case gif = 2
    /// El formato JPEG.
    case jpeg = 3
    /// El formato PNG.
    case png = 4
}

/// Las claves del diccionario de propiedades al guardar una representación
/// (`AppKit.NSBitmapImageRep.PropertyKey`).
public struct NSBitmapImageRepPropertyKey: Hashable, Sendable {
    /// La cadena que nombra la propiedad en AppKit.
    public let rawValue: String

    /// Crea una clave con el nombre crudo dado.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    /// La clave de la calidad de compresión JPEG
    /// (`AppKit.NSBitmapImageRep.PropertyKey.compressionFactor`).
    public static let compressionFactor = NSBitmapImageRepPropertyKey(rawValue: "NSImageCompressionFactor")
}

/// El nombre de un espacio de color (`AppKit.NSColorSpaceName`).
public struct NSColorSpaceName: Hashable, Sendable {
    /// La cadena que nombra el espacio en AppKit.
    public let rawValue: String

    /// Crea un nombre con la cadena cruda dada.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    /// El espacio de color RGB del dispositivo
    /// (`AppKit.NSColorSpaceName.deviceRGB`).
    public static let deviceRGB = NSColorSpaceName(rawValue: "NSDeviceRGBColorSpace")
}

/// Una representación de una imagen como mapa de bits, con su tamaño, profundidad y
/// espacio de color (`AppKit.NSBitmapImageRep`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda un mínimo de datos; leer y
///   escribir los píxeles reales no está implementado todavía.
public final class NSBitmapImageRep {
    /// Crea la representación desde los planos de píxeles que la app ya tiene
    /// (`AppKit.NSBitmapImageRep.init(bitmapDataPlanes:pixelsWide:...)`).
    ///
    /// - Note: Pending in AtomicKit: guarda el tamaño y la descripción, pero no copia ni
    ///   gestiona los píxeles todavía.
    public init?(
        bitmapDataPlanes planes: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?,
        pixelsWide width: Int,
        pixelsHigh height: Int,
        bitsPerSample bps: Int,
        samplesPerPixel spp: Int,
        hasAlpha alpha: Bool,
        isPlanar: Bool,
        colorSpaceName: NSColorSpaceName,
        bytesPerRow bpr: Int,
        bitsPerPixel bpp: Int
    ) {
        AtomicKitPending.note("NSBitmapImageRep.init(bitmapDataPlanes:pixelsWide:...)")
    }

    /// Crea la representación decodificando los datos dados
    /// (`AppKit.NSBitmapImageRep.init(data:)`).
    ///
    /// - Note: Pending in AtomicKit: devuelve `nil` siempre; no decodifica imágenes
    ///   todavía.
    public convenience init?(data data: Data) {
        AtomicKitPending.note("NSBitmapImageRep.init(data:)")
        return nil
    }

    /// Guarda la representación en el formato dado con las propiedades dadas
    /// (`AppKit.NSBitmapImageRep.representation(using:properties:)`).
    ///
    /// - Note: Pending in AtomicKit: devuelve `nil` siempre; no codifica imágenes
    ///   todavía.
    public func representation(
        using storageType: NSBitmapImageRepFileType,
        properties: [NSBitmapImageRepPropertyKey: Any]
    ) -> Data? {
        AtomicKitPending.note("NSBitmapImageRep.representation(using:properties:)")
        return nil
    }
}
#endif
