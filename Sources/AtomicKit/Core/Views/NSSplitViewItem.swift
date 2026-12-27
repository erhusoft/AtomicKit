#if !canImport(AppKit)
import Foundation
import AtomicGraphics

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

    /// How other panes respond when a pane collapses.
    public enum CollapseBehavior: Int, Sendable {
        /// Uses the default resizing behavior.
        case `default` = 0
        /// Prefers resizing the split view.
        case preferResizingSplitViewWithFixedSiblings = 1
        /// Prefers resizing the sibling panes.
        case preferResizingSiblingsWithFixedSplitView = 2
        /// Determines sizes from layout constraints.
        case useConstraints = 3
    }

    private var pendingIsCollapsed: Bool = false

    /// Whether this pane is collapsed.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var isCollapsed: Bool {
        get {
            AtomicKitPending.note("NSSplitViewItem.isCollapsed")
            return pendingIsCollapsed
        }
        set {
            AtomicKitPending.note("NSSplitViewItem.isCollapsed")
            pendingIsCollapsed = newValue
        }
    }

    private var pendingIsSpringLoaded: Bool = false

    /// Whether this pane responds to spring-loading.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var isSpringLoaded: Bool {
        get {
            AtomicKitPending.note("NSSplitViewItem.isSpringLoaded")
            return pendingIsSpringLoaded
        }
        set {
            AtomicKitPending.note("NSSplitViewItem.isSpringLoaded")
            pendingIsSpringLoaded = newValue
        }
    }

    private var pendingMinimumThickness: AtomicGraphics.CGFloat = 0

    /// The lower bound on the thickness of the pane.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var minimumThickness: AtomicGraphics.CGFloat {
        get {
            AtomicKitPending.note("NSSplitViewItem.minimumThickness")
            return pendingMinimumThickness
        }
        set {
            AtomicKitPending.note("NSSplitViewItem.minimumThickness")
            pendingMinimumThickness = newValue
        }
    }

    private var pendingMaximumThickness: AtomicGraphics.CGFloat = .greatestFiniteMagnitude

    /// The upper bound on the thickness of the pane.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var maximumThickness: AtomicGraphics.CGFloat {
        get {
            AtomicKitPending.note("NSSplitViewItem.maximumThickness")
            return pendingMaximumThickness
        }
        set {
            AtomicKitPending.note("NSSplitViewItem.maximumThickness")
            pendingMaximumThickness = newValue
        }
    }

    private var pendingCollapseBehavior: NSSplitViewItem.CollapseBehavior = .default

    /// The resizing rule for a collapsing pane.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var collapseBehavior: NSSplitViewItem.CollapseBehavior {
        get {
            AtomicKitPending.note("NSSplitViewItem.collapseBehavior")
            return pendingCollapseBehavior
        }
        set {
            AtomicKitPending.note("NSSplitViewItem.collapseBehavior")
            pendingCollapseBehavior = newValue
        }
    }

    private var pendingTitlebarSeparatorStyle: NSTitlebarSeparatorStyle = .automatic

    /// The appearance of the separator joining the pane to the title bar.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var titlebarSeparatorStyle: NSTitlebarSeparatorStyle {
        get {
            AtomicKitPending.note("NSSplitViewItem.titlebarSeparatorStyle")
            return pendingTitlebarSeparatorStyle
        }
        set {
            AtomicKitPending.note("NSSplitViewItem.titlebarSeparatorStyle")
            pendingTitlebarSeparatorStyle = newValue
        }
    }

    /// Creates an item for a sidebar pane.
    ///
    /// - Note: Pending in AtomicKit: Stores the controller without configuring pane behavior.
    public convenience init(sidebarWithViewController viewController: NSViewController) {
        AtomicKitPending.note("NSSplitViewItem.init(sidebarWithViewController:)")
        self.init(viewController: viewController)
    }

    /// Creates an item for a inspector pane.
    ///
    /// - Note: Pending in AtomicKit: Stores the controller without configuring pane behavior.
    public convenience init(inspectorWithViewController viewController: NSViewController) {
        AtomicKitPending.note("NSSplitViewItem.init(inspectorWithViewController:)")
        self.init(viewController: viewController)
    }

    /// Returns the proxy used to animate changes to the pane.
    ///
    /// - Note: Pending in AtomicKit: Returns the item directly so assignments can update stored state.
    public func animator() -> Self {
        AtomicKitPending.note("NSSplitViewItem.animator()")
        return self
    }

    private var pendingHoldingPriority: NSLayoutConstraint.Priority = .defaultLow

    /// The resistance to changing the pane thickness.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var holdingPriority: NSLayoutConstraint.Priority {
        get {
            AtomicKitPending.note("NSSplitViewItem.holdingPriority")
            return pendingHoldingPriority
        }
        set {
            AtomicKitPending.note("NSSplitViewItem.holdingPriority")
            pendingHoldingPriority = newValue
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
