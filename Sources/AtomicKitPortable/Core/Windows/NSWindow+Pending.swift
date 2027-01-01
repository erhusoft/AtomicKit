import Foundation
#if canImport(AppKit)
import AppKit
#endif

// MARK: - Pending members of NSWindow

extension NSWindow {
    /// Los botones de la barra de título: cerrar, minimizar y ampliar
    /// (`AppKit.NSWindow.ButtonType`). Sus casos guardan los valores que AppKit les da.
    public enum ButtonType: Int, Sendable {
        /// El botón que cierra la ventana (el de la izquierda en macOS).
        case closeButton = 0
        /// El botón que la reduce al Dock.
        case miniaturizeButton = 1
        /// El botón que la amplía o la devuelve a su tamaño.
        case zoomButton = 2
    }

    /// La altura a la que una ventana flota sobre las demás
    /// (`AppKit.NSWindow.Level`). Sus casos guardan los niveles de AppKit.
    /// The name under which the frame of a window is kept (`AppKit.NSWindow.FrameAutosaveName`).
    public typealias FrameAutosaveName = String

    public struct Level: RawRepresentable, Equatable, Sendable {
        /// El nivel que AppKit asigna a las ventanas normales.
        public static let normal = Level(rawValue: 0)
        /// El nivel de las ventanas que flotan sobre las normales.
        public static let floating = Level(rawValue: 3)
        /// El nivel de los paneles modales.
        public static let modalPanel = Level(rawValue: 8)

        /// El número de nivel que AppKit usa internamente.
        public var rawValue: Int

        /// Crea un nivel con el número crudo de AppKit.
        public init(rawValue: Int) {
            self.rawValue = rawValue
        }
    }

    /// The delegate receiving window lifecycle callbacks (`AppKit.NSWindow.delegate`).
    open var delegate: (any NSWindowDelegate)? {
        get { pendingDelegate }
        set { pendingDelegate = newValue }
    }

    /// The z-order level at which the window floats relative to other windows (`AppKit.NSWindow.level`).
    public var level: Level {
        get { pendingLevel }
        set {
            pendingLevel = newValue
            applyWindowLevel()
        }
    }

    /// The user-interface identifier associated with this window (`AppKit.NSWindow.identifier`).
    public var identifier: (any NSUserInterfaceItemIdentification)? {
        get { pendingIdentifier }
        set { pendingIdentifier = newValue }
    }
}
