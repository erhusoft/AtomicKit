#if !canImport(AppKit)
import Foundation

// MARK: - NSWindowDelegate

/// Receives window lifecycle callbacks (`AppKit.NSWindowDelegate`).
@MainActor
public protocol NSWindowDelegate: AnyObject {
    /// Asked before closing the window: returning `false` keeps the window open.
    func windowShouldClose(_ sender: NSWindow) -> Bool
    /// Called just before the window closes.
    func windowWillClose(_ notification: Notification)
    /// Called after the window becomes the key window.
    func windowDidBecomeKey(_ notification: Notification)
    /// Called after the window stops being the key window.
    func windowDidResignKey(_ notification: Notification)
    /// Called after the window's frame size changes.
    func windowDidResize(_ notification: Notification)
    /// Called after the window moves on screen.
    func windowDidMove(_ notification: Notification)
    /// The undo manager the window gives its views: `nil` lets the window use its own.
    func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager?
}

extension NSWindowDelegate {
    /// Windows close without veto by default.
    public func windowShouldClose(_ sender: NSWindow) -> Bool { true }
    public func windowWillClose(_ notification: Notification) {}
    public func windowDidBecomeKey(_ notification: Notification) {}
    public func windowDidResignKey(_ notification: Notification) {}
    public func windowDidResize(_ notification: Notification) {}
    public func windowDidMove(_ notification: Notification) {}
    public func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? { nil }
}

// MARK: - NSWindowController

/// Un controlador que posee una ventana y vive con ella (`AppKit.NSWindowController`).
///
/// - Note: Pending in AtomicKit: no carga ventanas de archivos de interfaz, no participa en la cadena de
///   respondedores y `shouldCascadeWindows` no escalona las ventanas todavía.
open class NSWindowController: NSResponder {
    /// La ventana que el controlador posee (`AppKit.NSWindowController.window`).
    open var window: NSWindow? {
        didSet {
            if oldValue?.windowController === self { oldValue?.windowController = nil }
            window?.windowController = self
        }
    }

    /// El documento de la ventana, si tiene uno (`AppKit.NSWindowController.document`).
    open weak var document: AnyObject?

    /// Si cada ventana nueva se pone un poco más abajo que la anterior
    /// (`AppKit.NSWindowController.shouldCascadeWindows`).
    open var shouldCascadeWindows = true

    /// Crea el controlador sobre una ventana que ya existe
    /// (`AppKit.NSWindowController.init(window:)`).
    public init(window: NSWindow?) {
        self.window = window
        super.init()
        window?.windowController = self
    }

    /// Muestra la ventana delante, con el teclado (`AppKit.NSWindowController.showWindow(_:)`).
    open func showWindow(_ sender: Any?) {
        window?.makeKeyAndOrderFront(nil)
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
