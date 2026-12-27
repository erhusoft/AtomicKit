#if !canImport(AppKit)
import Foundation

/// Una vista traslúcida que difumina lo que hay detrás de la ventana
/// (`AppKit.NSVisualEffectView`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda sus propiedades; el desenfoque
///   del fondo se dibuja con Acrylic en las ventanas que lo piden por su cuenta, y esta
///   vista no dibuja material propio todavía.
open class NSVisualEffectView: NSView {
    /// Lo que la vista traslúcida difumina (`AppKit.NSVisualEffectView.Material`).
    public enum Material: Int, Sendable {
        /// El material de las barras de título y encabezados.
        case headerView = 4
        /// El material del fondo de una ventana con contenido.
        case windowBackground = 5
        /// El material de los menús y listas de sugerencias.
        case menu = 7
        /// El material de las barras laterales, con su tinte del escritorio.
        case sidebar = 8
        /// El material de las barajas de medios, muy translúcido.
        case hudWindow = 13
        /// El material de las ventanas de texto completo.
        case fullScreenUI = 15
    }

    /// Cómo la vista mezcla su material con el fondo (`AppKit.NSVisualEffectView.BlendingMode`).
    public enum BlendingMode: Int, Sendable {
        /// Mezcla detrás de la propia ventana.
        case behindWindow = 0
        /// Mezcla con lo dibujado dentro de la ventana.
        case withinWindow = 1
    }

    /// El estado del material (`AppKit.NSVisualEffectView.State`).
    public enum State: Int, Sendable {
        /// El material sigue al estado activo de la ventana.
        case followsWindowActiveState = 0
        /// El material siempre activo.
        case active = 1
        /// El material siempre inactivo.
        case inactive = 2
    }

    /// El material que la vista difumina (`AppKit.NSVisualEffectView.material`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; la vista no dibuja el
    ///   material todavía.
    open var material: Material {
        get { AtomicKitPending.note("NSVisualEffectView.material"); return pendingMaterial }
        set {
            AtomicKitPending.note("NSVisualEffectView.material")
            pendingMaterial = newValue
        }
    }

    /// Cómo la vista mezcla su material (`AppKit.NSVisualEffectView.blendingMode`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; la mezcla no se aplica
    ///   todavía.
    open var blendingMode: BlendingMode {
        get { AtomicKitPending.note("NSVisualEffectView.blendingMode"); return pendingBlendingMode }
        set {
            AtomicKitPending.note("NSVisualEffectView.blendingMode")
            pendingBlendingMode = newValue
        }
    }

    /// El estado del material (`AppKit.NSVisualEffectView.state`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; no cambia el dibujo
    ///   todavía.
    open var state: State {
        get { AtomicKitPending.note("NSVisualEffectView.state"); return pendingState }
        set {
            AtomicKitPending.note("NSVisualEffectView.state")
            pendingState = newValue
        }
    }

    private var pendingMaterial: Material = .sidebar
    private var pendingBlendingMode: BlendingMode = .behindWindow
    private var pendingState: State = .followsWindowActiveState

    /// Crea la vista traslúcida en el rectángulo dado (`AppKit.NSVisualEffectView.init(frame:)`).
    public override init(frame: NSRect) {
        super.init(frame: frame)
    }
}
#endif
