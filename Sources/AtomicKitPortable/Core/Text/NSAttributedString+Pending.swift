#if !canImport(AppKit)
import Foundation
import AtomicCoreText

// MARK: - Claves de atributos y dibujo (AppKit)

extension NSAttributedString.Key {
    /// La clave de la fuente del texto (`AppKit.NSAttributedString.Key.font`).
    ///
    /// - Note: Pending in AtomicKit: la clave lleva su valor real de AppKit, pero nada
    ///   la lee todavía.
    public static let font = NSAttributedString.Key(rawValue: "NSFont")

    /// La clave del color del texto (`AppKit.NSAttributedString.Key.foregroundColor`).
    ///
    /// - Note: Pending in AtomicKit: la clave lleva su valor real de AppKit, pero nada
    ///   la lee todavía.
    public static let foregroundColor = NSAttributedString.Key(rawValue: "NSColor")

    /// How far apart the characters are moved, in points (`AppKit.NSAttributedString.Key.kern`).
    public static let kern = NSAttributedString.Key(rawValue: "NSKern")
    /// Which ligatures are used (`AppKit.NSAttributedString.Key.ligature`).
    public static let ligature = NSAttributedString.Key(rawValue: "NSLigature")
    /// The color behind the text (`AppKit.NSAttributedString.Key.backgroundColor`).
    public static let backgroundColor = NSAttributedString.Key(rawValue: "NSBackgroundColor")
    /// How the text is underlined (`AppKit.NSAttributedString.Key.underlineStyle`).
    public static let underlineStyle = NSAttributedString.Key(rawValue: "NSUnderline")
    /// The color of the underline (`AppKit.NSAttributedString.Key.underlineColor`).
    public static let underlineColor = NSAttributedString.Key(rawValue: "NSUnderlineColor")
    // `.paragraphStyle` ("NSParagraphStyle") is with NSParagraphStyle.
    /// How far the text goes up from the baseline, in points (`AppKit.NSAttributedString.Key.baselineOffset`).
    public static let baselineOffset = NSAttributedString.Key(rawValue: "NSBaselineOffset")
}

// CoreText paints text in the NSColor of `.foregroundColor`, as on the Mac.
extension NSColor: CTColorProviding {}

extension NSAttributedString {
    /// Dibuja el texto en el punto dado, con la fuente y color de sus atributos
    /// (`AppKit.NSAttributedString.draw(at:)`).
    ///
    /// - Note: Pending in AtomicKit: no dibuja todavía.
    public func draw(at point: NSPoint) {
        AtomicKitPending.note("NSAttributedString.draw(at:)")
    }
}

// MARK: - Tipos que las apps piden por su nombre

/// El tipo de los campos que anuncian qué contenido esperan
/// (`AppKit.NSTextContentType`).
///
/// - Note: Pending in AtomicKit: el tipo existe con sus casos de valor real; ninguna
///   pieza lo consulta todavía.
public struct NSTextContentType: Hashable, Sendable {
    /// La cadena que nombra el contenido esperado.
    public let rawValue: String

    /// Crea un tipo de contenido con la cadena cruda dada.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    /// El campo espera un código de un solo uso
    /// (`AppKit.NSTextContentType.oneTimeCode`).
    public static let oneTimeCode = NSTextContentType(rawValue: "NSTextContentTypeOneTimeCode")
}

/// Los atributos que las apps de texto conocen por nombre
/// (`AppKit.AttributeScopes.AppKitAttributes`).
///
/// - Note: Pending in AtomicKit: el tipo existe para que el código compile; ningún
///   atributo responde todavía.
extension AttributeScopes {
    /// Los atributos propios de AppKit (`AppKit.AttributeScopes.AppKitAttributes`).
    public struct AppKitAttributes {}
}

extension AttributeScopes.AppKitAttributes {
    /// El color del texto como atributo
    /// (`AppKit.AttributeScopes.AppKitAttributes.foregroundColor`).
    ///
    /// - Note: Pending in AtomicKit: devuelve la clave sin conexiones todavía.
    public var foregroundColor: NSAttributedString.Key {
        AtomicKitPending.note("AttributeScopes.AppKitAttributes.foregroundColor")
        return .foregroundColor
    }
}
#endif
