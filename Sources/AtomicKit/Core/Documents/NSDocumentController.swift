#if !canImport(AppKit)
import Foundation

/// Un documento que la app abre, guarda y muestra (`AppKit.NSDocument`).
///
/// - Note: Pending in AtomicKit: el tipo existe para completar las firmas que lo
///   piden; no lee ni guarda contenidos todavía.
open class NSDocument {}

/// La puerta de la app a sus documentos: abrir, guardar y gestionarlos
/// (`AppKit.NSDocumentController`).
///
/// - Note: Pending in AtomicKit: el tipo existe con su instancias compartida; abrir
///   documentos no lee contenidos todavía.
open class NSDocumentController {
    /// El controlador de documentos compartido de la app
    /// (`AppKit.NSDocumentController.shared`).
    ///
    /// - Note: Pending in AtomicKit: crea un controlador propio de la app; no comparte
    ///   estado con el sistema todavía.
    public static var shared: NSDocumentController {
        AtomicKitPending.note("NSDocumentController.shared")
        return NSDocumentController()
    }

    /// Abre el archivo dado como documento y avisa en `completionHandler` con el
    /// documento, la dirección definitiva y un error si hubo
    /// (`AppKit.NSDocumentController.openDocument(withContentsOf:display:completionHandler:)`).
    ///
    /// - Note: Pending in AtomicKit: avisa con `nil` como documento y un error; no lee
    ///   el archivo todavía.
    open func openDocument(
        withContentsOf url: URL,
        display displayDocument: Bool,
        completionHandler: @escaping (NSDocument?, Bool, (any Error)?) -> Void
    ) {
        AtomicKitPending.note("NSDocumentController.openDocument(withContentsOf:display:completionHandler:)")
        completionHandler(nil, url, NSError(domain: NSCocoaErrorDomain, code: 256))
    }

    /// Crea el controlador (`AppKit.NSDocumentController.init()`).
    public init() {}
}
#endif
