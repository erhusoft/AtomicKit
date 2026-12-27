#if !canImport(AppKit)
import Foundation

/// El estado en el que va un reconocedor de gestos
/// (`AppKit.NSGestureRecognizer.State`). Sus casos guardan los valores de AppKit.
public enum NSGestureRecognizerState: Int, Sendable {
    /// El gesto puede empezar si el apuntador sigue su pista.
    case possible = 0
    /// El gesto acaba de reconocerse.
    case began = 1
    /// El gesto se reconocido y sigue cambiando.
    case changed = 2
    /// El gesto terminó bien.
    case ended = 3
    /// El gesto se canceló por el sistema.
    case cancelled = 4
    /// El gesto terminó mal.
    case failed = 5
}

/// El objeto que reconoce gestos del apuntador sobre una vista
/// (`AppKit.NSGestureRecognizer`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda el blanco y la acción que le
///   dan; ningún gesto se reconoce todavía.
open class NSGestureRecognizer {
    /// El estado en el que va el gesto (`AppKit.NSGestureRecognizer.state`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; ningún gesto se reconoce
    ///   todavía.
    open var state: NSGestureRecognizerState {
        get { AtomicKitPending.note("NSGestureRecognizer.state"); return pendingState }
        set {
            AtomicKitPending.note("NSGestureRecognizer.state")
            pendingState = newValue
        }
    }

    private var pendingState: NSGestureRecognizerState = .possible
    private weak var pendingTarget: AnyObject?
    private let pendingAction: Selector?

    /// Crea el reconocedor que llama a `action` del `target` al reconocer el gesto
    /// (`AppKit.NSGestureRecognizer.init(target:action:)`).
    ///
    /// - Note: Pending in AtomicKit: Stores the target and selector. Invoking
    ///   the action requires a Swift action dispatch mechanism.
    public init(target: Any?, action: Selector?) {
        self.pendingTarget = target as? AnyObject
        self.pendingAction = action
    }

    /// Dónde está el apuntador dentro de la vista dada
    /// (`AppKit.NSGestureRecognizer.location(in:)`).
    ///
    /// - Note: Pending in AtomicKit: devuelve el punto en el origen; no sigue al
    ///   apuntador todavía.
    open func location(in view: NSView?) -> NSPoint {
        AtomicKitPending.note("NSGestureRecognizer.location(in:)")
        return NSPoint(x: 0, y: 0)
    }
}

/// El reconocedor de una pulsación larga con el botón quieto
/// (`AppKit.NSPressGestureRecognizer`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda su duración mínima; no
///   reconoce la pulsación todavía.
open class NSPressGestureRecognizer: NSGestureRecognizer {
    /// Cuántos segundos tiene que estar el botón quieto para reconocer la pulsación
    /// (`AppKit.NSPressGestureRecognizer.minimumPressDuration`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; no se reconoce todavía.
    open var minimumPressDuration: TimeInterval {
        get { AtomicKitPending.note("NSPressGestureRecognizer.minimumPressDuration"); return pendingMinimumPressDuration }
        set {
            AtomicKitPending.note("NSPressGestureRecognizer.minimumPressDuration")
            pendingMinimumPressDuration = newValue
        }
    }

    private var pendingMinimumPressDuration: TimeInterval = 0.5
}
#endif
