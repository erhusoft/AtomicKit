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

    /// The material rendered by this visual effect view (`AppKit.NSVisualEffectView.material`).
    open var material: Material = .sidebar {
        didSet {
            if material != oldValue { needsDisplay = true }
        }
    }

    /// How the view blends its material (`AppKit.NSVisualEffectView.blendingMode`).
    open var blendingMode: BlendingMode = .behindWindow {
        didSet {
            if blendingMode != oldValue { needsDisplay = true }
        }
    }

    /// Whether the material is active (`AppKit.NSVisualEffectView.state`).
    open var state: State = .followsWindowActiveState {
        didSet {
            if state != oldValue { needsDisplay = true }
        }
    }

    /// Creates the visual effect view in `frame` (`AppKit.NSVisualEffectView.init(frame:)`).
    public override init(frame: NSRect) {
        super.init(frame: frame)
    }
}
#endif
