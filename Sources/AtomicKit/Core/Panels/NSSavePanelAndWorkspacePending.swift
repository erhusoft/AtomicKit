import Foundation
#if canImport(AppKit)
import AppKit
#elseif canImport(WinSDK)
import WinSDK
#endif

// MARK: - Pending members of NSSavePanel

extension NSSavePanel {
    /// The text of the default confirmation button (`AppKit.NSSavePanel.prompt`).
    public var prompt: String! {
        get { pendingPrompt }
        set { pendingPrompt = newValue }
    }

    /// Whether the panel allows the user to create directories (`AppKit.NSSavePanel.canCreateDirectories`).
    public var canCreateDirectories: Bool {
        get { pendingCanCreateDirectories }
        set { pendingCanCreateDirectories = newValue }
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

    /// Reveals `fileURLs` in the system file manager (Finder on macOS, Explorer on Windows).
    public func activateFileViewerSelecting(_ fileURLs: [URL]) {
        guard !fileURLs.isEmpty else { return }
        #if canImport(AppKit)
        AppKit.NSWorkspace.shared.activateFileViewerSelecting(fileURLs)
        #elseif canImport(WinSDK)
        for url in fileURLs where url.isFileURL {
            let winPath = url.path.replacingOccurrences(of: "/", with: "\\")
            let trimmed = winPath.hasPrefix("\\") && winPath.dropFirst().dropFirst().first == ":"
                ? String(winPath.dropFirst())
                : winPath
            let args = "/select,\"\(trimmed)\""
            "open".withCString(encodedAs: UTF16.self) { op in
                "explorer.exe".withCString(encodedAs: UTF16.self) { exe in
                    args.withCString(encodedAs: UTF16.self) { params in
                        _ = ShellExecuteW(nil, op, exe, params, nil, SW_SHOWNORMAL)
                    }
                }
            }
        }
        #endif
    }
}
