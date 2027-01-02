#if !canImport(AppKit)
import Foundation
import AtomicGraphics

// MARK: - Auto Layout

/// A relation between the sides or measures of two views, or of one view and a constant (`AppKit.NSLayoutConstraint`).
///
/// AtomicKit solves what cell views and simple containers ask: sides, centers and measures tied to those of the
/// superview, of siblings or to constants, with a multiplier and a constant; measures that are greater or less than
/// a constant; and the intrinsic size of a view for what the constraints leave open. Priorities below required are
/// kept but not weighed: every constraint holds.
@MainActor
open class NSLayoutConstraint: NSObject {
    /// How the two sides of a constraint compare (`AppKit.NSLayoutConstraint.Relation`).
    public enum Relation: Int, Sendable {
        case lessThanOrEqual = -1
        case equal = 0
        case greaterThanOrEqual = 1
    }

    /// The first view of the relation (`AppKit.NSLayoutConstraint.firstItem`).
    open private(set) weak var firstItem: AnyObject?
    /// The side or measure of the first view (`AppKit.NSLayoutConstraint.firstAttribute`).
    public let firstAttribute: NSLayoutConstraint.Attribute
    /// How the first side compares with the second (`AppKit.NSLayoutConstraint.relation`).
    public let relation: NSLayoutConstraint.Relation
    /// The second view, or nil for a constant (`AppKit.NSLayoutConstraint.secondItem`).
    open private(set) weak var secondItem: AnyObject?
    /// The side or measure of the second view (`AppKit.NSLayoutConstraint.secondAttribute`).
    public let secondAttribute: NSLayoutConstraint.Attribute
    /// What the second side is multiplied by (`AppKit.NSLayoutConstraint.multiplier`).
    public let multiplier: AtomicGraphics.CGFloat

    /// What is added to the second side (`AppKit.NSLayoutConstraint.constant`). Changing it places the views again.
    open var constant: AtomicGraphics.CGFloat {
        didSet { if constant != oldValue { owner?.constraintsDidChange() } }
    }

    /// How much the constraint weighs against others (`AppKit.NSLayoutConstraint.priority`).
    open var priority: NSLayoutConstraint.Priority = .required

    /// A name for the constraint, for debugging (`AppKit.NSLayoutConstraint.identifier`).
    open var identifier: String?

    /// Whether the constraint places views (`AppKit.NSLayoutConstraint.isActive`). It is held by the nearest view
    /// that holds both of its views, as in AppKit.
    open var isActive: Bool {
        get { owner != nil }
        set {
            guard newValue != isActive else { return }
            if newValue {
                guard let holder = NSLayoutConstraint.commonAncestor(firstItem as? NSView, secondItem as? NSView) else { return }
                holder.addConstraint(self)
            } else {
                owner?.removeConstraint(self)
            }
        }
    }

    /// The view that holds the constraint while it is active.
    weak var owner: NSView?

    /// Creates a constraint between two sides or measures
    /// (`AppKit.NSLayoutConstraint.init(item:attribute:relatedBy:toItem:attribute:multiplier:constant:)`):
    /// `item.attribute` relates to `toItem.attribute * multiplier + constant`.
    public init(item view1: Any, attribute attr1: NSLayoutConstraint.Attribute, relatedBy relation: NSLayoutConstraint.Relation,
                toItem view2: Any?, attribute attr2: NSLayoutConstraint.Attribute, multiplier: AtomicGraphics.CGFloat,
                constant c: AtomicGraphics.CGFloat) {
        self.firstItem = view1 as AnyObject
        self.firstAttribute = attr1
        self.relation = relation
        self.secondItem = view2.map { $0 as AnyObject }
        self.secondAttribute = view2 == nil ? .notAnAttribute : attr2
        self.multiplier = multiplier
        self.constant = c
        super.init()
    }

    /// Makes the constraints active (`AppKit.NSLayoutConstraint.activate(_:)`).
    public static func activate(_ constraints: [NSLayoutConstraint]) {
        for constraint in constraints { constraint.isActive = true }
    }

    /// Makes the constraints inactive (`AppKit.NSLayoutConstraint.deactivate(_:)`).
    public static func deactivate(_ constraints: [NSLayoutConstraint]) {
        for constraint in constraints { constraint.isActive = false }
    }

    /// The nearest view that holds both views, one of them itself; the view alone when there is one.
    static func commonAncestor(_ first: NSView?, _ second: NSView?) -> NSView? {
        guard let first else { return second }
        guard let second else { return first }
        var ancestors = Set<ObjectIdentifier>()
        var view: NSView? = first
        while let current = view {
            ancestors.insert(ObjectIdentifier(current))
            view = current.superview
        }
        view = second
        while let current = view {
            if ancestors.contains(ObjectIdentifier(current)) { return current }
            view = current.superview
        }
        return nil
    }
}

extension NSLayoutConstraint.Priority {
    /// A priority from its numeric value (`AppKit.NSLayoutConstraint.Priority.init(_:)`).
    public init(_ rawValue: Float) {
        self.init(rawValue: rawValue)
    }

    /// A constraint that must hold.
    public static let required = Self(rawValue: 1000)
    /// The priority with which a control resists growing or shrinking.
    public static let defaultHigh = Self(rawValue: 750)
    /// The priority of dragging a split that can resize its window.
    public static let dragThatCanResizeWindow = Self(rawValue: 510)
    /// The priority with which a window keeps its size.
    public static let windowSizeStayPut = Self(rawValue: 500)
    /// The priority of dragging a split that cannot resize its window.
    public static let dragThatCannotResizeWindow = Self(rawValue: 490)
    /// The priority with which a view is made as small as it fits.
    public static let fittingSizeCompression = Self(rawValue: 50)
}

/// A side or measure of a view, to relate it with constraints (`AppKit.NSLayoutAnchor`).
@MainActor
open class NSLayoutAnchor<AnchorType: AnyObject>: NSObject {
    /// The view whose side or measure this is.
    let item: NSView
    /// Which side or measure.
    let attribute: NSLayoutConstraint.Attribute

    init(item: NSView, attribute: NSLayoutConstraint.Attribute) {
        self.item = item
        self.attribute = attribute
        super.init()
    }

    private func constraint(_ relation: NSLayoutConstraint.Relation, _ anchor: NSLayoutAnchor<AnchorType>,
                            _ constant: AtomicGraphics.CGFloat) -> NSLayoutConstraint {
        NSLayoutConstraint(item: item, attribute: attribute, relatedBy: relation, toItem: anchor.item,
                           attribute: anchor.attribute, multiplier: 1, constant: constant)
    }

    /// This side equals another (`AppKit.NSLayoutAnchor.constraint(equalTo:)`).
    open func constraint(equalTo anchor: NSLayoutAnchor<AnchorType>) -> NSLayoutConstraint {
        constraint(.equal, anchor, 0)
    }

    /// This side equals another plus a constant (`AppKit.NSLayoutAnchor.constraint(equalTo:constant:)`).
    open func constraint(equalTo anchor: NSLayoutAnchor<AnchorType>, constant c: AtomicGraphics.CGFloat) -> NSLayoutConstraint {
        constraint(.equal, anchor, c)
    }

    /// This side is at least another (`AppKit.NSLayoutAnchor.constraint(greaterThanOrEqualTo:)`).
    open func constraint(greaterThanOrEqualTo anchor: NSLayoutAnchor<AnchorType>) -> NSLayoutConstraint {
        constraint(.greaterThanOrEqual, anchor, 0)
    }

    /// This side is at least another plus a constant (`AppKit.NSLayoutAnchor.constraint(greaterThanOrEqualTo:constant:)`).
    open func constraint(greaterThanOrEqualTo anchor: NSLayoutAnchor<AnchorType>, constant c: AtomicGraphics.CGFloat) -> NSLayoutConstraint {
        constraint(.greaterThanOrEqual, anchor, c)
    }

    /// This side is at most another (`AppKit.NSLayoutAnchor.constraint(lessThanOrEqualTo:)`).
    open func constraint(lessThanOrEqualTo anchor: NSLayoutAnchor<AnchorType>) -> NSLayoutConstraint {
        constraint(.lessThanOrEqual, anchor, 0)
    }

    /// This side is at most another plus a constant (`AppKit.NSLayoutAnchor.constraint(lessThanOrEqualTo:constant:)`).
    open func constraint(lessThanOrEqualTo anchor: NSLayoutAnchor<AnchorType>, constant c: AtomicGraphics.CGFloat) -> NSLayoutConstraint {
        constraint(.lessThanOrEqual, anchor, c)
    }
}

/// A horizontal side or center of a view (`AppKit.NSLayoutXAxisAnchor`).
@MainActor
open class NSLayoutXAxisAnchor: NSLayoutAnchor<NSLayoutXAxisAnchor> {}

/// A vertical side, center or baseline of a view (`AppKit.NSLayoutYAxisAnchor`).
@MainActor
open class NSLayoutYAxisAnchor: NSLayoutAnchor<NSLayoutYAxisAnchor> {}

/// The width or height of a view (`AppKit.NSLayoutDimension`).
@MainActor
open class NSLayoutDimension: NSLayoutAnchor<NSLayoutDimension> {
    private func constant(_ relation: NSLayoutConstraint.Relation, _ c: AtomicGraphics.CGFloat) -> NSLayoutConstraint {
        NSLayoutConstraint(item: item, attribute: attribute, relatedBy: relation, toItem: nil,
                           attribute: .notAnAttribute, multiplier: 1, constant: c)
    }

    /// This measure is a constant (`AppKit.NSLayoutDimension.constraint(equalToConstant:)`).
    open func constraint(equalToConstant c: AtomicGraphics.CGFloat) -> NSLayoutConstraint { constant(.equal, c) }

    /// This measure is at least a constant (`AppKit.NSLayoutDimension.constraint(greaterThanOrEqualToConstant:)`).
    open func constraint(greaterThanOrEqualToConstant c: AtomicGraphics.CGFloat) -> NSLayoutConstraint {
        constant(.greaterThanOrEqual, c)
    }

    /// This measure is at most a constant (`AppKit.NSLayoutDimension.constraint(lessThanOrEqualToConstant:)`).
    open func constraint(lessThanOrEqualToConstant c: AtomicGraphics.CGFloat) -> NSLayoutConstraint {
        constant(.lessThanOrEqual, c)
    }

    /// This measure is another times a multiplier (`AppKit.NSLayoutDimension.constraint(equalTo:multiplier:)`).
    open func constraint(equalTo anchor: NSLayoutDimension, multiplier m: AtomicGraphics.CGFloat) -> NSLayoutConstraint {
        constraint(equalTo: anchor, multiplier: m, constant: 0)
    }

    /// This measure is another times a multiplier plus a constant
    /// (`AppKit.NSLayoutDimension.constraint(equalTo:multiplier:constant:)`).
    open func constraint(equalTo anchor: NSLayoutDimension, multiplier m: AtomicGraphics.CGFloat,
                         constant c: AtomicGraphics.CGFloat) -> NSLayoutConstraint {
        NSLayoutConstraint(item: item, attribute: attribute, relatedBy: .equal, toItem: anchor.item,
                           attribute: anchor.attribute, multiplier: m, constant: c)
    }
}

// MARK: - Solving

/// Places the views the constraints of one view relate, along one axis at a time.
@MainActor
struct LayoutSolver {
    /// What is known of one view along one axis, in the coordinates of the holder, from the top and the left.
    struct Span {
        var start: Double?
        var end: Double?
        var center: Double?
        var length: Double?

        /// Fills in what two known values give.
        mutating func complete() {
            for _ in 0..<2 {
                if length == nil {
                    if let start, let end { length = end - start }
                    else if let start, let center { length = 2 * (center - start) }
                    else if let end, let center { length = 2 * (end - center) }
                }
                if let length {
                    if start == nil {
                        if let end { start = end - length } else if let center { start = center - length / 2 }
                    }
                    if let start {
                        if end == nil { end = start + length }
                        if center == nil { center = start + length / 2 }
                    }
                }
            }
        }

        subscript(_ part: Part) -> Double? {
            get {
                switch part {
                case .start: return start
                case .end: return end
                case .center: return center
                case .length: return length
                }
            }
            set {
                switch part {
                case .start: start = newValue
                case .end: end = newValue
                case .center: center = newValue
                case .length: length = newValue
                }
            }
        }
    }

    enum Part { case start, end, center, length }

    /// The axis and part of an attribute.
    static func part(of attribute: NSLayoutConstraint.Attribute) -> (horizontal: Bool, part: Part)? {
        switch attribute {
        case .left, .leading: return (true, .start)
        case .right, .trailing: return (true, .end)
        case .centerX: return (true, .center)
        case .width: return (true, .length)
        case .top, .firstBaseline: return (false, .start)
        case .bottom, .lastBaseline: return (false, .end)
        case .centerY: return (false, .center)
        case .height: return (false, .length)
        case .notAnAttribute: return nil
        }
    }

    let holder: NSView
    let constraints: [NSLayoutConstraint]

    /// The views the solver places: those that do not turn their frames into constraints.
    private func isPlaced(_ view: NSView) -> Bool {
        view !== holder && !view.translatesAutoresizingMaskIntoConstraints && view.isDescendant(of: holder)
    }

    /// The frame of a view in the coordinates of the holder.
    private func frameInHolder(_ view: NSView) -> NSRect {
        if view === holder { return NSRect(origin: .zero, size: holder.frame.size) }
        guard let superview = view.superview else { return view.frame }
        let origin = holder.convert(view.frame.origin, from: superview)
        return NSRect(origin: origin, size: view.frame.size)
    }

    private func known(_ view: NSView, horizontal: Bool) -> Span {
        let frame = frameInHolder(view)
        return horizontal
            ? Span(start: frame.minX, end: frame.maxX, center: frame.midX, length: frame.width)
            : Span(start: frame.minY, end: frame.maxY, center: frame.midY, length: frame.height)
    }

    /// Solves both axes and sets the frames that change.
    func solve() {
        let views = placedViews()
        guard !views.isEmpty else { return }
        let horizontal = solve(views, horizontal: true)
        let vertical = solve(views, horizontal: false)
        for view in views {
            let key = ObjectIdentifier(view)
            guard let x = horizontal[key], let y = vertical[key] else { continue }
            // Sides land on whole points: those across on the nearest, those down on the nearest from the bottom,
            // as AppKit rounds in its coordinates, which start at the bottom.
            let left = x.start!.rounded(), right = x.end!.rounded()
            let top = NSLayoutConstraint.roundHalfDown(y.start!), bottom = NSLayoutConstraint.roundHalfDown(y.end!)
            var frame = NSRect(x: left, y: top, width: max(0, right - left), height: max(0, bottom - top))
            if let superview = view.superview, superview !== holder {
                frame.origin = superview.convert(frame.origin, from: holder)
            }
            if view.frame != frame { view.frame = frame }
        }
    }

    private func placedViews() -> [NSView] {
        var seen = Set<ObjectIdentifier>()
        var views: [NSView] = []
        for constraint in constraints {
            for case let view as NSView in [constraint.firstItem, constraint.secondItem] where isPlaced(view) {
                if seen.insert(ObjectIdentifier(view)).inserted { views.append(view) }
            }
        }
        return views
    }

    private func solve(_ views: [NSView], horizontal: Bool) -> [ObjectIdentifier: Span] {
        var spans: [ObjectIdentifier: Span] = [:]
        for view in views { spans[ObjectIdentifier(view)] = Span() }
        func span(_ view: NSView) -> Span {
            spans[ObjectIdentifier(view)] ?? known(view, horizontal: horizontal)
        }
        let relevant = constraints.filter { LayoutSolver.part(of: $0.firstAttribute)?.horizontal == horizontal }
        // The equalities pass values along until nothing more is learned.
        for _ in 0..<(relevant.count + 2) {
            var learned = false
            for constraint in relevant where constraint.relation == .equal {
                guard let first = constraint.firstItem as? NSView,
                      let firstPart = LayoutSolver.part(of: constraint.firstAttribute)?.part else { continue }
                let second = constraint.secondItem as? NSView
                let secondPart = LayoutSolver.part(of: constraint.secondAttribute)?.part
                let secondValue: Double?
                if let second, let secondPart { secondValue = span(second)[secondPart] } else if second == nil { secondValue = 0 } else { continue }
                if isPlaced(first), span(first)[firstPart] == nil, let secondValue {
                    spans[ObjectIdentifier(first)]![firstPart] = constraint.multiplier * secondValue + constraint.constant
                    spans[ObjectIdentifier(first)]!.complete()
                    learned = true
                } else if let second, isPlaced(second), let secondPart, span(second)[secondPart] == nil,
                          let firstValue = span(first)[firstPart], constraint.multiplier != 0 {
                    spans[ObjectIdentifier(second)]![secondPart] = (firstValue - constraint.constant) / constraint.multiplier
                    spans[ObjectIdentifier(second)]!.complete()
                    learned = true
                }
            }
            if !learned { break }
        }
        // What the equalities leave open takes the intrinsic size, or the size and place the view has.
        for view in views {
            var current = spans[ObjectIdentifier(view)]!
            if current.length == nil {
                let intrinsic = horizontal ? view.intrinsicContentSize.width : view.intrinsicContentSize.height
                let frame = frameInHolder(view)
                current.length = intrinsic >= 0 ? intrinsic : (horizontal ? frame.width : frame.height)
            }
            current.complete()
            if current.start == nil {
                let frame = frameInHolder(view)
                current.start = horizontal ? frame.minX : frame.minY
                current.complete()
            }
            spans[ObjectIdentifier(view)] = current
        }
        // The inequalities hold last: a measure grows or shrinks to its bound, a side moves to it.
        for constraint in relevant where constraint.relation != .equal {
            guard let first = constraint.firstItem as? NSView, isPlaced(first),
                  let firstPart = LayoutSolver.part(of: constraint.firstAttribute)?.part else { continue }
            let bound: Double
            if let second = constraint.secondItem as? NSView {
                guard let secondPart = LayoutSolver.part(of: constraint.secondAttribute)?.part,
                      let value = span(second)[secondPart] else { continue }
                bound = constraint.multiplier * value + constraint.constant
            } else {
                bound = constraint.constant
            }
            var current = spans[ObjectIdentifier(first)]!
            guard let value = current[firstPart] else { continue }
            let holds = constraint.relation == .greaterThanOrEqual ? value >= bound : value <= bound
            guard !holds else { continue }
            if firstPart == .length {
                current = Span(start: current.start, end: nil, center: nil, length: bound)
            } else {
                let delta = bound - value
                current = Span(start: current.start.map { $0 + delta }, end: nil, center: nil, length: current.length)
            }
            current.complete()
            spans[ObjectIdentifier(first)] = current
        }
        return spans
    }
}

extension NSLayoutConstraint {
    /// Rounds to the nearest whole point, a half going up the screen.
    nonisolated static func roundHalfDown(_ value: Double) -> Double {
        (value - 0.5).rounded(.up)
    }
}
#endif
