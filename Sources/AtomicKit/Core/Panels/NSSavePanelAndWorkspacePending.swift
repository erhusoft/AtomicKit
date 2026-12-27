import Foundation

// MARK: - Pending members of NSSavePanel

extension NSSavePanel {
    /// El texto del botón de confirmación del panel (`AppKit.NSSavePanel.prompt`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; el panel nativo no toma
    ///   el texto todavía.
    public var prompt: String! {
        get { AtomicKitPending.note("NSSavePanel.prompt"); return pendingPrompt }
        set {
            AtomicKitPending.note("NSSavePanel.prompt")
            pendingPrompt = newValue
        }
    }

    /// Si el panel deja crear carpetas nuevas (`AppKit.NSSavePanel.canCreateDirectories`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; el panel nativo no toma
    ///   la opción todavía.
    public var canCreateDirectories: Bool {
        get { AtomicKitPending.note("NSSavePanel.canCreateDirectories"); return pendingCanCreateDirectories }
        set {
            AtomicKitPending.note("NSSavePanel.canCreateDirectories")
            pendingCanCreateDirectories = newValue
        }
    }
}

// MARK: - Pending members of NSWorkspace

extension NSWorkspace {
    /// El tipo de permiso que una operación pide del usuario
    /// (`AppKit.NSWorkspace.AuthorizationType`).
    ///
    /// - Note: Pending in AtomicKit: los casos existen con los nombres de AppKit; no
    ///   hay permisos del sistema que pedir todavía.
    public enum AuthorizationType: Int, Sendable {
        /// Permiso para crear enlaces simbólicos.
        case createSymbolicLink
        /// Permiso para cambiar atributos de archivos.
        case setAttributes
        /// Permiso para reemplazar archivos.
        case replaceFile
    }

    /// El permiso que el sistema concedió a la app (`AppKit.NSWorkspace.Authorization`).
    ///
    /// - Note: Pending in AtomicKit: el tipo existe para completar las firmas que lo
    ///   piden; no representa un permiso real todavía.
    public final class Authorization {}

    /// Pide al usuario el permiso dado para las direcciones dadas
    /// (`AppKit.NSWorkspace.requestAuthorization(to:completionHandler:)`).
    ///
    /// - Note: Pending in AtomicKit: avisa en stderr y contesta con permiso `nil` y sin
    ///   error; no hay diálogo del sistema todavía.
    public func requestAuthorization(
        to type: AuthorizationType,
        completionHandler: @escaping (Authorization?, (any Error)?) -> Void
    ) {
        AtomicKitPending.note("NSWorkspace.requestAuthorization(to:completionHandler:)")
        completionHandler(nil, nil)
    }

    /// Activa el Finder mostrando los archivos dados seleccionados
    /// (`AppKit.NSWorkspace.activateFileViewerSelecting(_:)`).
    ///
    /// - Note: Pending in AtomicKit: no activa el Finder todavía.
    public func activateFileViewerSelecting(_ fileURLs: [URL]) {
        AtomicKitPending.note("NSWorkspace.activateFileViewerSelecting(_:)")
    }
}
