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
    public struct Level: RawRepresentable, Equatable, Sendable {
        /// El nivel que AppKit asigna a las ventanas normales.
        public static let normal = Level(rawValue: 0)
        /// El nivel de las ventanas que flotan sobre las normales.
        public static let floating = Level(rawValue: 3)

        /// El número de nivel que AppKit usa internamente.
        public var rawValue: Int

        /// Crea un nivel con el número crudo de AppKit.
        public init(rawValue: Int) {
            self.rawValue = rawValue
        }
    }

    /// El objeto que avisa de la vida de la ventana (`AppKit.NSWindow.delegate`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve, y `windowShouldClose(_:)`
    ///   se consulta al cerrar; los demás avisos del delegado no se entregan todavía.
    open var delegate: (any NSWindowDelegate)? {
        get { AtomicKitPending.note("NSWindow.delegate"); return pendingDelegate }
        set {
            AtomicKitPending.note("NSWindow.delegate")
            pendingDelegate = newValue
        }
    }

    /// La altura a la que la ventana flota sobre las demás (`AppKit.NSWindow.level`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve, pero no reordena ventanas
    ///   en pantalla todavía.
    public var level: Level {
        get { AtomicKitPending.note("NSWindow.level"); return pendingLevel }
        set {
            AtomicKitPending.note("NSWindow.level")
            pendingLevel = newValue
        }
    }

    /// El botón de la barra de título del tipo dado (`AppKit.NSWindow.standardWindowButton(_:)`).
    ///
    /// - Note: Pending in AtomicKit: devuelve `nil` siempre; las ventanas pintan los
    ///   semáforos por su cuenta y no exponen botones de sistema todavía.
    public func standardWindowButton(_ buttonType: ButtonType) -> NSButton? {
        AtomicKitPending.note("NSWindow.standardWindowButton(_:)")
        return nil
    }

    /// El nombre que distingue esta ventana como pieza de la interfaz
    /// (`AppKit.NSWindow.identifier`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; ninguna pieza lo consulta
    ///   todavía.
    public var identifier: (any NSUserInterfaceItemIdentification)? {
        get { AtomicKitPending.note("NSWindow.identifier"); return pendingIdentifier }
        set {
            AtomicKitPending.note("NSWindow.identifier")
            pendingIdentifier = newValue
        }
    }
}
