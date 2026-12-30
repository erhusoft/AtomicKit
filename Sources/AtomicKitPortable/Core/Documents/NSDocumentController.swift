#if !canImport(AppKit)
import Foundation

/// La puerta de la app a sus documentos: abrir, guardar y gestionarlos
/// (`AppKit.NSDocumentController`).
///
/// - Note: Pending in AtomicKit: el tipo existe con su instancias compartida; abrir
///   documentos no lee contenidos todavía.
@MainActor
open class NSDocumentController {
    private var pendingDocuments: [NSDocument] = []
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
    /// documento, si ya estaba abierto y un error si hubo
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
        completionHandler(nil, false, CocoaError(.featureUnsupported))
    }

    /// The documents registered with the controller.
    ///
    /// - Note: Pending in AtomicKit: Returns the stored documents.
    open var documents: [NSDocument] {
        AtomicKitPending.note("NSDocumentController.documents")
        return pendingDocuments
    }

    /// Registers a document with the controller.
    ///
    /// - Note: Pending in AtomicKit: Stores a reference to the document.
    open func addDocument(_ document: NSDocument) {
        AtomicKitPending.note("NSDocumentController.addDocument(_:)")
        if !pendingDocuments.contains(where: { $0 === document }) {
            pendingDocuments.append(document)
        }
    }

    /// Unregisters a document.
    ///
    /// - Note: Pending in AtomicKit: Removes the stored reference.
    open func removeDocument(_ document: NSDocument) {
        AtomicKitPending.note("NSDocumentController.removeDocument(_:)")
        pendingDocuments.removeAll { $0 === document }
    }

    /// Starts opening a document in response to an action.
    ///
    /// - Note: Pending in AtomicKit: Requires the application document picker.
    open func openDocument(_ sender: Any?) {
        AtomicKitPending.note("NSDocumentController.openDocument(_:)")
    }

    /// Crea el controlador (`AppKit.NSDocumentController.init()`).
    public init() {}
}
#endif
