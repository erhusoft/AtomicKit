import Foundation

// MARK: - Pending members of NSView

extension NSView {
    /// Whether the frame of the view stays as it is set, rather than placed by constraints
    /// (`AppKit.NSView.translatesAutoresizingMaskIntoConstraints`). Views made in code start with it on.
    open var translatesAutoresizingMaskIntoConstraints: Bool {
        get { pendingTranslatesAutoresizingMaskIntoConstraints }
        set {
            guard newValue != pendingTranslatesAutoresizingMaskIntoConstraints else { return }
            pendingTranslatesAutoresizingMaskIntoConstraints = newValue
            #if !canImport(AppKit)
            superview?.constraintsDidChange()
            #endif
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
    /// The top side (`AppKit.NSView.topAnchor`).
    open var topAnchor: NSLayoutYAxisAnchor { NSLayoutYAxisAnchor(item: self, attribute: .top) }
    /// The bottom side (`AppKit.NSView.bottomAnchor`).
    open var bottomAnchor: NSLayoutYAxisAnchor { NSLayoutYAxisAnchor(item: self, attribute: .bottom) }
    /// The leading side, the left one in left-to-right text (`AppKit.NSView.leadingAnchor`).
    open var leadingAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor(item: self, attribute: .leading) }
    /// The trailing side, the right one in left-to-right text (`AppKit.NSView.trailingAnchor`).
    open var trailingAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor(item: self, attribute: .trailing) }
    /// The left side (`AppKit.NSView.leftAnchor`).
    open var leftAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor(item: self, attribute: .left) }
    /// The right side (`AppKit.NSView.rightAnchor`).
    open var rightAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor(item: self, attribute: .right) }
    /// The horizontal center (`AppKit.NSView.centerXAnchor`).
    open var centerXAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor(item: self, attribute: .centerX) }
    /// The vertical center (`AppKit.NSView.centerYAnchor`).
    open var centerYAnchor: NSLayoutYAxisAnchor { NSLayoutYAxisAnchor(item: self, attribute: .centerY) }
    /// The first baseline; AtomicKit takes the top side (`AppKit.NSView.firstBaselineAnchor`).
    open var firstBaselineAnchor: NSLayoutYAxisAnchor { NSLayoutYAxisAnchor(item: self, attribute: .firstBaseline) }
    /// The last baseline; AtomicKit takes the bottom side (`AppKit.NSView.lastBaselineAnchor`).
    open var lastBaselineAnchor: NSLayoutYAxisAnchor { NSLayoutYAxisAnchor(item: self, attribute: .lastBaseline) }
    /// The width (`AppKit.NSView.widthAnchor`).
    open var widthAnchor: NSLayoutDimension { NSLayoutDimension(item: self, attribute: .width) }
    /// The height (`AppKit.NSView.heightAnchor`).
    open var heightAnchor: NSLayoutDimension { NSLayoutDimension(item: self, attribute: .height) }

    /// The constraints the view holds (`AppKit.NSView.constraints`).
    open var constraints: [NSLayoutConstraint] { heldConstraints }

    /// Holds a constraint, which becomes active (`AppKit.NSView.addConstraint(_:)`).
    open func addConstraint(_ constraint: NSLayoutConstraint) {
        guard constraint.owner !== self else { return }
        constraint.owner?.removeConstraint(constraint)
        constraint.owner = self
        heldConstraints.append(constraint)
        NSView.heldConstraintCount += 1
        constraintsDidChange()
    }

    /// Holds constraints, which become active (`AppKit.NSView.addConstraints(_:)`).
    open func addConstraints(_ constraints: [NSLayoutConstraint]) {
        for constraint in constraints { addConstraint(constraint) }
    }

    /// Lets a constraint go, which becomes inactive (`AppKit.NSView.removeConstraint(_:)`).
    open func removeConstraint(_ constraint: NSLayoutConstraint) {
        guard constraint.owner === self else { return }
        heldConstraints.removeAll { $0 === constraint }
        constraint.owner = nil
        NSView.heldConstraintCount -= 1
        constraintsDidChange()
    }

    /// Lets constraints go (`AppKit.NSView.removeConstraints(_:)`).
    open func removeConstraints(_ constraints: [NSLayoutConstraint]) {
        for constraint in constraints { removeConstraint(constraint) }
    }

    /// The intrinsic size changed: the constraints place the view again (`AppKit.NSView.invalidateIntrinsicContentSize()`).
    open func invalidateIntrinsicContentSize() {
        superview?.constraintsDidChange()
    }

    /// The constraints this view holds changed: the views they place take their places again, and so do the
    /// subviews of its superview, which place the view when it holds measures of its own.
    func constraintsDidChange() {
        needsLayout = true
        applyConstraints()
        superview?.applyConstraints()
    }

    /// Whether a constraint is about this view alone: a measure of its own.
    private func isOwnMeasure(_ constraint: NSLayoutConstraint) -> Bool {
        constraint.firstItem === self && (constraint.secondItem == nil || constraint.secondItem === self)
    }

    /// Places the views that the constraints of this view relate, with the measures those views hold for
    /// themselves, and the subviews that hold measures of their own.
    func applyConstraints() {
        guard NSView.heldConstraintCount > 0 else { return }
        var all = heldConstraints.filter { !isOwnMeasure($0) }
        var included = Set<ObjectIdentifier>()
        var views: [NSView] = []
        for constraint in all {
            for case let view as NSView in [constraint.firstItem, constraint.secondItem] where view !== self {
                if included.insert(ObjectIdentifier(view)).inserted { views.append(view) }
            }
        }
        for subview in subviews where !subview.heldConstraints.isEmpty && included.insert(ObjectIdentifier(subview)).inserted {
            views.append(subview)
        }
        for view in views {
            all.append(contentsOf: view.heldConstraints.filter { view.isOwnMeasure($0) })
        }
        guard !all.isEmpty else { return }
        LayoutSolver(holder: self, constraints: all).solve()
    }
    #endif
}
