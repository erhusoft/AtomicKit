#if !canImport(AppKit)
import Foundation

/// Una sección de una vista dividida (`AppKit.NSSplitViewItem`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda sus propiedades; ninguna vista
///   dividida lo usa todavía.
open class NSSplitViewItem {
    /// El controlador de vistas que llena la sección
    /// (`AppKit.NSSplitViewItem.viewController`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; la sección no dibuja la
    ///   vista del controlador todavía.
    open var viewController: NSViewController {
        get { AtomicKitPending.note("NSSplitViewItem.viewController"); return pendingViewController }
        set {
            AtomicKitPending.note("NSSplitViewItem.viewController")
            pendingViewController = newValue
        }
    }

    /// Si el usuario puede plegar la sección con el separador
    /// (`AppKit.NSSplitViewItem.canCollapse`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; el plegado no está
    ///   conectado todavía.
    open var canCollapse: Bool {
        get { AtomicKitPending.note("NSSplitViewItem.canCollapse"); return pendingCanCollapse }
        set {
            AtomicKitPending.note("NSSplitViewItem.canCollapse")
            pendingCanCollapse = newValue
        }
    }

    private var pendingViewController: NSViewController
    private var pendingCanCollapse = false

    /// Crea la sección con el controlador dado
    /// (`AppKit.NSSplitViewItem.init(viewController:)`).
    public init(viewController: NSViewController) {
        self.pendingViewController = viewController
    }
}
#endif
