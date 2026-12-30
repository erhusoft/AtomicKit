#if !canImport(AppKit)
import Foundation

// MARK: - Auto Layout shells

/// Una restricción entre dos piezas de la interfaz (`AppKit.NSLayoutConstraint`).
///
/// - Note: Pending in AtomicKit: las restricciones se pueden crear y activar sin error,
///   pero no acomodan ninguna vista todavía.
public class NSLayoutConstraint {
    /// Si la restricción participa en el acomodo (`AppKit.NSLayoutConstraint.isActive`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; activarla no acomoda nada.
    public var isActive: Bool = false

    /// Activa todas las restricciones dadas (`AppKit.NSLayoutConstraint.activate(_:)`).
    ///
    /// - Note: Pending in AtomicKit: marca las restricciones como activas; no acomoda
    ///   ninguna vista todavía.
    public static func activate(_ constraints: [NSLayoutConstraint]) {
        AtomicKitPending.note("NSLayoutConstraint.activate(_:)")
        for constraint in constraints { constraint.isActive = true }
    }

    /// Crea una restricción sin relaciones (`AppKit.NSLayoutConstraint.init()`).
    init() {}
}

/// El lado de una vista al que se puede amarrar una restricción
/// (`AppKit.NSLayoutAnchor`).
///
/// - Note: Pending in AtomicKit: las restricciones que crea no acomodan ninguna vista
///   todavía.
public class NSLayoutAnchor<AnchorType> {
    /// Crea una restricción que iguala este lado con el de otra vista
    /// (`AppKit.NSLayoutAnchor.constraint(equalTo:)`).
    ///
    /// - Note: Pending in AtomicKit: devuelve una restricción sin efecto todavía.
    public func constraint(equalTo anchor: NSLayoutAnchor<AnchorType>) -> NSLayoutConstraint {
        AtomicKitPending.note("NSLayoutAnchor.constraint(equalTo:)")
        return NSLayoutConstraint()
    }

    /// Crea una restricción sin relaciones (`AppKit.NSLayoutAnchor.init()`).
    public init() {}
}

/// El lado horizontal de una vista (`AppKit.NSLayoutXAxisAnchor`).
public final class NSLayoutXAxisAnchor: NSLayoutAnchor<NSLayoutXAxisAnchor> {}

/// El lado vertical de una vista (`AppKit.NSLayoutYAxisAnchor`).
public final class NSLayoutYAxisAnchor: NSLayoutAnchor<NSLayoutYAxisAnchor> {}
#endif
