#if !canImport(AppKit)
import Foundation

/// Un degradado entre dos o más colores (`AppKit.NSGradient`).
///
/// - Note: Pending in AtomicKit: guarda los colores que le dan, pero dibujarlo no
///   dibuja todavía.
public final class NSGradient {
    /// El color con el que empieza el degradado.
    private let startingColor: NSColor
    /// El color con el que termina el degradado.
    private let endingColor: NSColor

    /// Crea un degradado de un color a otro
    /// (`AppKit.NSGradient.init(starting:ending:)`); falla si falta un color.
    public convenience init?(starting startingColor: NSColor, ending endingColor: NSColor) {
        AtomicKitPending.note("NSGradient.init(starting:ending:)")
        self.init(colors: [startingColor, endingColor])
    }

    /// Guarda los colores del degradado en orden.
    private init(colors: [NSColor]) {
        self.startingColor = colors.first ?? .white
        self.endingColor = colors.last ?? .white
    }

    /// Dibuja el degradado dentro del rectángulo dado, girado el ángulo dado
    /// (`AppKit.NSGradient.draw(in:angle:)`).
    ///
    /// - Note: Pending in AtomicKit: no dibuja todavía.
    public func draw(in rect: NSRect, angle: Double) {
        AtomicKitPending.note("NSGradient.draw(in:angle:)")
    }

    /// Dibuja el degradado a lo largo de la trayectoria dada
    /// (`AppKit.NSGradient.draw(in:angle:)`).
    ///
    /// - Note: Pending in AtomicKit: no dibuja todavía.
    public func draw(in path: NSBezierPath, angle: Double) {
        AtomicKitPending.note("NSGradient.draw(in:angle:)")
    }
}
#endif
