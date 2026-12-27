#if !canImport(AppKit)
import Foundation

// MARK: - NSWindowDelegate

/// El objeto que una ventana avisa de su vida: cierres, movimientos y cambios de pantalla
/// (`AppKit.NSWindowDelegate`).
///
/// - Note: Pending in AtomicKit: el protocolo existe para que el código compile; de los avisos
///   solo `windowShouldClose(_:)` se entrega hoy, y los demás no se llaman todavía.
public protocol NSWindowDelegate: AnyObject {
    /// Preguntado antes de cerrar la ventana: devolver `false` deja la ventana abierta
    /// (`AppKit.NSWindowDelegate.windowShouldClose(_:)`).
    func windowShouldClose(_ sender: NSWindow) -> Bool
}

extension NSWindowDelegate {
    /// Por defecto las ventanas se cierran sin preguntar.
    public func windowShouldClose(_ sender: NSWindow) -> Bool { true }
}

// MARK: - NSWindowController

/// Un controlador que posee una ventana y vive con ella (`AppKit.NSWindowController`).
///
/// - Note: Pending in AtomicKit: guarda la ventana que le dan, pero no carga ventanas de
///   archivos de interfaz ni participa en la cadena de respondedores todavía.
open class NSWindowController: NSResponder {
    /// La ventana que el controlador posee (`AppKit.NSWindowController.window`).
    open var window: NSWindow? {
        didSet { AtomicKitPending.note("NSWindowController.window") }
    }

    /// Crea el controlador sobre una ventana que ya existe
    /// (`AppKit.NSWindowController.init(window:)`).
    public init(window: NSWindow?) {
        self.window = window
        super.init()
    }

    /// Crea el controlador sin ventana; la tomará de un archivo de interfaz
    /// (`AppKit.NSWindowController.init()`).
    public override init() {
        self.window = nil
        super.init()
    }
}

// MARK: - NSUserInterfaceItemIdentification

/// El contrato que cumple el nombre de una pieza de la interfaz
/// (`AppKit.NSUserInterfaceItemIdentification`).
///
/// - Note: Pending in AtomicKit: el protocolo existe para completar las firmas que lo
///   piden (como `NSWindow.identifier`); ninguna pieza consulta el nombre todavía.
public protocol NSUserInterfaceItemIdentification: AnyObject {}

/// El nombre de una pieza de la interfaz (`AppKit.NSUserInterfaceItemIdentifier`).
///
/// - Note: Pending in AtomicKit: se puede crear, guardar y comparar, pero ninguna pieza
///   de la interfaz lo consulta todavía.
public final class NSUserInterfaceItemIdentifier: NSUserInterfaceItemIdentification, RawRepresentable, Hashable, Sendable {
    /// La cadena con la que se bautizó la pieza.
    public let rawValue: String

    /// Crea un identificador con el nombre dado (`AppKit.NSUserInterfaceItemIdentifier.init(_:)`).
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// Creates an identifier from its stored string value.
    public convenience init(rawValue: String) {
        self.init(rawValue)
    }

    public static func == (a: NSUserInterfaceItemIdentifier, b: NSUserInterfaceItemIdentifier) -> Bool {
        a.rawValue == b.rawValue
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(rawValue)
    }
}
#endif
