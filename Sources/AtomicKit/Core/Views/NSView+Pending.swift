import Foundation

// MARK: - Pending members of NSView

extension NSView {
    /// Si la vista no se dibuja ni participa en el acomodo (`AppKit.NSView.isHidden`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve, pero la vista todavía se
    ///   dibuja aunque esté marcada como escondida.
    open var isHidden: Bool {
        get { AtomicKitPending.note("NSView.isHidden"); return pendingIsHidden }
        set {
            AtomicKitPending.note("NSView.isHidden")
            pendingIsHidden = newValue
        }
    }

    /// Si el acomodo automático puede traducir el marco de la vista en restricciones
    /// (`AppKit.NSView.translatesAutoresizingMaskIntoConstraints`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; el acomodo automático no
    ///   está conectado todavía.
    open var translatesAutoresizingMaskIntoConstraints: Bool {
        get {
            AtomicKitPending.note("NSView.translatesAutoresizingMaskIntoConstraints")
            return pendingTranslatesAutoresizingMaskIntoConstraints
        }
        set {
            AtomicKitPending.note("NSView.translatesAutoresizingMaskIntoConstraints")
            pendingTranslatesAutoresizingMaskIntoConstraints = newValue
        }
    }

    /// Los datos PDF que dibujan la vista dentro del rectángulo dado
    /// (`AppKit.NSView.dataWithPDF(inside:)`).
    ///
    /// - Note: Pending in AtomicKit: devuelve datos vacíos; la vista no se exporta a PDF
    ///   todavía.
    open func dataWithPDF(inside rect: NSRect) -> Data {
        AtomicKitPending.note("NSView.dataWithPDF(inside:)")
        return Data()
    }

    #if !canImport(AppKit)
    /// El lado superior de la vista, para amarrarlo con restricciones
    /// (`AppKit.NSView.topAnchor`).
    ///
    /// - Note: Pending in AtomicKit: las restricciones que crea no acomodan ninguna
    ///   vista todavía.
    open var topAnchor: NSLayoutAnchor<NSLayoutYAxisAnchor> {
        AtomicKitPending.note("NSView.topAnchor")
        return NSLayoutYAxisAnchor()
    }

    /// El lado inferior de la vista, para amarrarlo con restricciones
    /// (`AppKit.NSView.bottomAnchor`).
    ///
    /// - Note: Pending in AtomicKit: las restricciones que crea no acomodan ninguna
    ///   vista todavía.
    open var bottomAnchor: NSLayoutAnchor<NSLayoutYAxisAnchor> {
        AtomicKitPending.note("NSView.bottomAnchor")
        return NSLayoutYAxisAnchor()
    }

    /// El lado izquierdo de la vista, para amarrarlo con restricciones
    /// (`AppKit.NSView.leadingAnchor`).
    ///
    /// - Note: Pending in AtomicKit: las restricciones que crea no acomodan ninguna
    ///   vista todavía.
    open var leadingAnchor: NSLayoutAnchor<NSLayoutXAxisAnchor> {
        AtomicKitPending.note("NSView.leadingAnchor")
        return NSLayoutXAxisAnchor()
    }

    /// El lado derecho de la vista, para amarrarlo con restricciones
    /// (`AppKit.NSView.trailingAnchor`).
    ///
    /// - Note: Pending in AtomicKit: las restricciones que crea no acomodan ninguna
    ///   vista todavía.
    open var trailingAnchor: NSLayoutAnchor<NSLayoutXAxisAnchor> {
        AtomicKitPending.note("NSView.trailingAnchor")
        return NSLayoutXAxisAnchor()
    }
    #endif
}
