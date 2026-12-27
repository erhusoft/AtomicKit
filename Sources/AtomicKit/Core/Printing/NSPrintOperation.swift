#if !canImport(AppKit)
import Foundation

/// La descripción de un trabajo de impresión (`AppKit.NSPrintInfo`).
///
/// - Note: Pending in AtomicKit: el tipo existe con su instancias compartida; nada de
///   la impresión consulta sus datos todavía.
open class NSPrintInfo {
    /// La información de impresión compartida de la app
    /// (`AppKit.NSPrintInfo.shared`).
    ///
    /// - Note: Pending in AtomicKit: crea una información por defecto; no lee los
    ///   ajustes de impresora todavía.
    public static var shared: NSPrintInfo {
        AtomicKitPending.note("NSPrintInfo.shared")
        return NSPrintInfo()
    }

    /// Crea la información de impresión por defecto (`AppKit.NSPrintInfo.init()`).
    public init() {}
}

/// Un trabajo de impresión sobre una vista (`AppKit.NSPrintOperation`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda sus propiedades; la operación
///   no imprime todavía.
open class NSPrintOperation {
    /// El nombre del trabajo que aparece en las colas de impresión
    /// (`AppKit.NSPrintOperation.jobTitle`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; nada lo consulta
    ///   todavía.
    open var jobTitle: String? {
        get { AtomicKitPending.note("NSPrintOperation.jobTitle"); return pendingJobTitle }
        set {
            AtomicKitPending.note("NSPrintOperation.jobTitle")
            pendingJobTitle = newValue
        }
    }

    /// Si se muestra el panel de progreso al imprimir
    /// (`AppKit.NSPrintOperation.showsProgressPanel`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; no se imprime todavía.
    open var showsProgressPanel: Bool {
        get { AtomicKitPending.note("NSPrintOperation.showsProgressPanel"); return pendingShowsProgressPanel }
        set {
            AtomicKitPending.note("NSPrintOperation.showsProgressPanel")
            pendingShowsProgressPanel = newValue
        }
    }

    /// Si se muestra el panel de opciones antes de imprimir
    /// (`AppKit.NSPrintOperation.showsPrintPanel`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; no se imprime todavía.
    open var showsPrintPanel: Bool {
        get { AtomicKitPending.note("NSPrintOperation.showsPrintPanel"); return pendingShowsPrintPanel }
        set {
            AtomicKitPending.note("NSPrintOperation.showsPrintPanel")
            pendingShowsPrintPanel = newValue
        }
    }

    private var pendingJobTitle: String?
    private var pendingShowsProgressPanel = true
    private var pendingShowsPrintPanel = true
    private let pendingView: NSView

    /// Crea el trabajo de impresión para la vista dada
    /// (`AppKit.NSPrintOperation.init(view:)`).
    public init(view: NSView) {
        self.pendingView = view
    }

    /// Ejecuta la impresión (`AppKit.NSPrintOperation.run()`).
    ///
    /// - Note: Pending in AtomicKit: no imprime todavía.
    open func run() {
        AtomicKitPending.note("NSPrintOperation.run()")
    }

    /// Ejecuta la impresión dentro de una sesión modal sobre la ventana dada, avisando
    /// al delegado por cada página (`AppKit.NSPrintOperation.runModal(for:delegate:didRun:contextInfo:)`).
    ///
    /// - Note: Pending in AtomicKit: no imprime y no llama al delegado todavía.
    open func runModal(
        for docWindow: NSWindow,
        delegate: Any?,
        didRun didRunSelector: Selector?,
        contextInfo: UnsafeMutableRawPointer?
    ) {
        AtomicKitPending.note("NSPrintOperation.runModal(for:delegate:didRun:contextInfo:)")
    }
}
#endif
