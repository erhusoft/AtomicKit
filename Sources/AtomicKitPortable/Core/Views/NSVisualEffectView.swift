#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// Una vista traslúcida que difumina lo que hay detrás de la ventana
/// (`AppKit.NSVisualEffectView`).
///
/// Con `.behindWindow` la vista no pinta nada: la ventana deja ver lo que hay detrás de ella en
/// ese lugar, con el Acrylic de Windows. Con `.withinWindow` pinta un material aproximado.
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
            guard blendingMode != oldValue else { return }
            needsDisplay = true
            behindWindowDidChange()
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

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSVisualEffectView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    /// The window that was told of this view the last time, to tell it again when the view leaves.
    private weak var toldWindow: NSWindow?

    /// Tells the windows that what shows behind them changed: the one it left, and the one it is in.
    private func behindWindowDidChange() {
        #if os(Windows)
        if let told = toldWindow, told !== window { NSWindow.platform?.behindWindowMaterialsDidChange(in: told) }
        toldWindow = window
        if let window { NSWindow.platform?.behindWindowMaterialsDidChange(in: window) }
        #endif
    }

    open override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        behindWindowDidChange()
    }

    open override var isHidden: Bool {
        didSet { if isHidden != oldValue { behindWindowDidChange() } }
    }

    open override func layout() {
        super.layout()
        behindWindowDidChange()
    }

    open override func draw(_ dirtyRect: NSRect) {
        // What is behind the window shows through it there: the window leaves the place to the system.
        guard blendingMode == .withinWindow else { return }
        #if canImport(WinSDK)
        guard let window, let target = window.renderTarget as? D2DNativeRenderTarget else { return }
        let isDark = window.isDark
        let isActive: Bool = switch state {
        case .active: true
        case .inactive: false
        case .followsWindowActiveState: window.isKeyWindow
        }
        let fill: (r: Double, g: Double, b: Double, a: Double) = switch (material, isDark) {
        case (.sidebar, true):      isActive ? (0.14, 0.14, 0.15, 0.86) : (0.16, 0.16, 0.17, 0.94)
        case (.sidebar, false):     isActive ? (0.94, 0.94, 0.95, 0.86) : (0.96, 0.96, 0.97, 0.94)
        case (.headerView, true):   (0.16, 0.16, 0.17, 0.92)
        case (.headerView, false):  (0.96, 0.96, 0.97, 0.92)
        case (.menu, true):         (0.15, 0.15, 0.16, 0.94)
        case (.menu, false):        (0.97, 0.97, 0.98, 0.94)
        case (.hudWindow, true):    (0.10, 0.10, 0.11, 0.82)
        case (.hudWindow, false):   (0.92, 0.92, 0.94, 0.82)
        case (.fullScreenUI, true): (0.08, 0.08, 0.09, 0.90)
        case (.fullScreenUI, false):(0.95, 0.95, 0.96, 0.90)
        case (.windowBackground, true):  (0.12, 0.12, 0.13, 1.0)
        case (.windowBackground, false): (0.96, 0.96, 0.96, 1.0)
        }
        target.fillRectangle(
            CGRect(x: dirtyRect.origin.x, y: dirtyRect.origin.y, width: dirtyRect.size.width, height: dirtyRect.size.height),
            color: CGColor(red: fill.r, green: fill.g, blue: fill.b, alpha: fill.a)
        )
        #endif
    }
}
#endif
