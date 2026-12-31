#if !canImport(AppKit)
import Foundation

/// La puerta de la app a sus documentos: abrir, crear y gestionarlos (`AppKit.NSDocumentController`).
///
/// Como en AppKit, el primer controlador que se crea es el de la app; una subclase dice qué clase de documento
/// tiene cada tipo con `documentClass(forType:)`, su tipo de archivo nuevo con `defaultType` y el tipo de un archivo
/// con `typeForContents(of:)`.
///
/// - Note: Pending in AtomicKit: no hay panel para abrir (`openDocument(_:)`), ni menú de recientes, y los tipos no
///   se leen de la información de la app.
@MainActor
open class NSDocumentController {
    private static var sharedInstance: NSDocumentController?
    private var openDocuments: [NSDocument] = []

    /// El controlador de documentos de la app: el primero que se creó (`AppKit.NSDocumentController.shared`).
    public static var shared: NSDocumentController {
        sharedInstance ?? NSDocumentController()
    }

    /// Crea el controlador; el primero es el de la app (`AppKit.NSDocumentController.init()`).
    public init() {
        if Self.sharedInstance == nil { Self.sharedInstance = self }
    }

    // MARK: Tipos

    /// Los nombres de las clases de documento de la app (`AppKit.NSDocumentController.documentClassNames`).
    open var documentClassNames: [String] { [] }

    /// El tipo de los documentos nuevos (`AppKit.NSDocumentController.defaultType`).
    open var defaultType: String? { nil }

    /// La clase de documento de un tipo (`AppKit.NSDocumentController.documentClass(forType:)`).
    open func documentClass(forType typeName: String) -> AnyClass? { nil }

    /// El tipo del contenido de un archivo (`AppKit.NSDocumentController.typeForContents(of:)`).
    open func typeForContents(of url: URL) throws -> String {
        throw CocoaError(.fileReadUnknown, userInfo: [NSURLErrorKey: url])
    }

    /// El nombre de un tipo para la gente (`AppKit.NSDocumentController.displayName(forType:)`).
    open func displayName(forType typeName: String) -> String? { typeName }

    // MARK: Documentos

    /// Los documentos abiertos (`AppKit.NSDocumentController.documents`).
    open var documents: [NSDocument] { openDocuments }

    /// Registra un documento (`AppKit.NSDocumentController.addDocument(_:)`).
    open func addDocument(_ document: NSDocument) {
        if !openDocuments.contains(where: { $0 === document }) { openDocuments.append(document) }
    }

    /// Olvida un documento (`AppKit.NSDocumentController.removeDocument(_:)`).
    open func removeDocument(_ document: NSDocument) {
        openDocuments.removeAll { $0 === document }
    }

    /// El documento abierto de un archivo (`AppKit.NSDocumentController.document(for:)`).
    open func document(for url: URL) -> NSDocument? {
        openDocuments.first { $0.fileURL?.standardizedFileURL == url.standardizedFileURL }
    }

    // MARK: Crear y abrir

    /// Crea un documento sin archivo de un tipo (`AppKit.NSDocumentController.makeUntitledDocument(ofType:)`).
    open func makeUntitledDocument(ofType typeName: String) throws -> NSDocument {
        guard let documentType = documentClass(forType: typeName) as? NSDocument.Type else {
            throw CocoaError(.fileReadUnknown)
        }
        return try documentType.init(type: typeName)
    }

    /// Crea un documento con lo que tiene un archivo
    /// (`AppKit.NSDocumentController.makeDocument(withContentsOf:ofType:)`).
    open func makeDocument(withContentsOf url: URL, ofType typeName: String) throws -> NSDocument {
        guard let documentType = documentClass(forType: typeName) as? NSDocument.Type else {
            throw CocoaError(.fileReadUnknown, userInfo: [NSURLErrorKey: url])
        }
        return try documentType.init(contentsOf: url, ofType: typeName)
    }

    /// Abre un documento nuevo del tipo de la app y, si se pide, lo muestra
    /// (`AppKit.NSDocumentController.openUntitledDocumentAndDisplay(_:)`).
    open func openUntitledDocumentAndDisplay(_ displayDocument: Bool) throws -> NSDocument {
        guard let type = defaultType else { throw CocoaError(.fileReadUnknown) }
        let document = try makeUntitledDocument(ofType: type)
        addDocument(document)
        if displayDocument {
            document.makeWindowControllers()
            document.showWindows()
        }
        return document
    }

    /// Abre un documento nuevo en una ventana (`AppKit.NSDocumentController.newDocument(_:)`).
    open func newDocument(_ sender: Any?) {
        _ = try? openUntitledDocumentAndDisplay(true)
    }

    /// Abre el documento de un archivo, o trae al frente el que ya estaba abierto, y avisa con el documento, si ya
    /// estaba abierto y el error, si hubo uno
    /// (`AppKit.NSDocumentController.openDocument(withContentsOf:display:completionHandler:)`).
    open func openDocument(
        withContentsOf url: URL,
        display displayDocument: Bool,
        completionHandler: @escaping (NSDocument?, Bool, (any Error)?) -> Void
    ) {
        if let existing = document(for: url) {
            if displayDocument { existing.showWindows() }
            completionHandler(existing, true, nil)
            return
        }
        do {
            let document = try makeDocument(withContentsOf: url, ofType: try typeForContents(of: url))
            addDocument(document)
            if displayDocument {
                document.makeWindowControllers()
                document.showWindows()
            }
            completionHandler(document, false, nil)
        } catch {
            completionHandler(nil, false, error)
        }
    }

    /// Abre el documento de un archivo: devuelve el documento y si ya estaba abierto
    /// (`AppKit.NSDocumentController.openDocument(withContentsOf:display:)`).
    open func openDocument(withContentsOf url: URL, display displayDocument: Bool) async throws -> (NSDocument, Bool) {
        var result: Result<(NSDocument, Bool), any Error> = .failure(CocoaError(.fileReadUnknown))
        openDocument(withContentsOf: url, display: displayDocument) { document, wasOpen, error in
            if let document { result = .success((document, wasOpen)) } else if let error { result = .failure(error) }
        }
        return try result.get()
    }

    /// Empieza a abrir un documento que elige la persona.
    ///
    /// - Note: Pending in AtomicKit: Requires the application document picker.
    open func openDocument(_ sender: Any?) {
        AtomicKitPending.note("NSDocumentController.openDocument(_:)")
    }
}
#endif
