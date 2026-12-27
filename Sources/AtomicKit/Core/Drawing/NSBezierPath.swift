#if !canImport(AppKit)
import Foundation

/// Una trayectoria de líneas y curvas que se rellena o traza
/// (`AppKit.NSBezierPath`).
///
/// - Note: Pending in AtomicKit: guarda los puntos que la app le da, pero rellenar y
///   trazar no dibujan todavía; van sobre el dibujo de AtomicGraphics más adelante.
open class NSBezierPath {
    /// Los puntos que la trayectoria lleva hasta ahora.
    private var points: [NSPoint] = []

    /// Crea una trayectoria vacía (`AppKit.NSBezierPath.init()`).
    public init() {}

    /// Crea la trayectoria de un rectángulo de esquinas redondeadas
    /// (`AppKit.NSBezierPath.init(roundedRect:xRadius:yRadius:)`).
    ///
    /// - Note: Pending in AtomicKit: no calcula los contornos del rectángulo todavía.
    public convenience init(roundedRect rect: NSRect, xRadius: Double, yRadius: Double) {
        AtomicKitPending.note("NSBezierPath.init(roundedRect:xRadius:yRadius:)")
        self.init()
    }

    /// Crea la trayectoria de una elipse dentro del rectángulo dado
    /// (`AppKit.NSBezierPath.init(ovalIn:)`).
    ///
    /// - Note: Pending in AtomicKit: no calcula el contorno de la elipse todavía.
    public convenience init(ovalIn rect: NSRect) {
        AtomicKitPending.note("NSBezierPath.init(ovalIn:)")
        self.init()
    }

    /// Empieza una figura nueva en el punto dado (`AppKit.NSBezierPath.move(to:)`).
    open func move(to point: NSPoint) {
        AtomicKitPending.note("NSBezierPath.move(to:)")
        points.append(point)
    }

    /// Trazado hasta el punto dado desde el último punto
    /// (`AppKit.NSBezierPath.line(to:)`).
    open func line(to point: NSPoint) {
        AtomicKitPending.note("NSBezierPath.line(to:)")
        points.append(point)
    }

    /// Cierra la figura actual volviendo al punto donde empezó
    /// (`AppKit.NSBezierPath.close()`).
    ///
    /// - Note: Pending in AtomicKit: no dibuja todavía.
    open func close() {
        AtomicKitPending.note("NSBezierPath.close()")
    }

    /// Rellena la trayectoria con el color de relleno actual
    /// (`AppKit.NSBezierPath.fill()`).
    ///
    /// - Note: Pending in AtomicKit: no dibuja todavía.
    open func fill() {
        AtomicKitPending.note("NSBezierPath.fill()")
    }
}
#endif
