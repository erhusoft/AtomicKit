#if canImport(AppKit)
import AppKit
import Foundation
import Testing

// What AppKit's Auto Layout does with the constraints cell views use, measured on the Mac.
// `Tests/AtomicKitTests/AutoLayoutAppKitAPITests.swift` runs the same checks against AtomicKit on Windows; only the
// helper at the top differs. Frames are compared from the top, where AtomicKit's coordinates start.

// MARK: Helper of the Mac

/// The frame of a view measured from the top of its superview.
@MainActor private func fromTop(_ view: NSView) -> NSRect {
    guard let superview = view.superview, !superview.isFlipped else { return view.frame }
    let frame = view.frame
    return NSRect(x: frame.minX, y: superview.frame.height - frame.maxY, width: frame.width, height: frame.height)
}

// MARK: Shared test data

/// A view whose content asks for a size, as a label does for its text.
@MainActor private final class SizedContent: NSView {
    let size: NSSize
    init(_ size: NSSize) {
        self.size = size
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
    }
    required init?(coder: NSCoder) { nil }
    override var intrinsicContentSize: NSSize { size }
}

@MainActor
@Suite("NativeMacAutoLayout", .serialized)
struct NativeMacAutoLayoutTests {
    @Test func constraintsDescribeTheirRelation() {
        let view = NSView()
        #expect(NSView.noIntrinsicMetric == -1)
        #expect(view.intrinsicContentSize == NSSize(width: -1, height: -1))
        #expect(view.translatesAutoresizingMaskIntoConstraints)
        let other = NSView()
        let constraint = view.leadingAnchor.constraint(equalTo: other.trailingAnchor, constant: 4)
        #expect(!constraint.isActive)
        #expect(constraint.firstItem === view)
        #expect(constraint.secondItem === other)
        #expect(constraint.firstAttribute == .leading)
        #expect(constraint.secondAttribute == .trailing)
        #expect(constraint.relation == .equal)
        #expect(constraint.multiplier == 1)
        #expect(constraint.constant == 4)
        #expect(constraint.priority == .required)
        let width = view.widthAnchor.constraint(equalToConstant: 16)
        #expect(width.secondItem == nil)
        #expect(width.secondAttribute == .notAnAttribute)
        #expect(view.heightAnchor.constraint(greaterThanOrEqualToConstant: 3).relation == .greaterThanOrEqual)
    }

    /// The cell of the find navigator: an icon and a label tied to the cell and to each other.
    @Test func aCellPlacesItsIconAndLabel() {
        let cell = NSTableCellView(frame: NSRect(x: 0, y: 0, width: 200, height: 40))
        let label = SizedContent(NSSize(width: 80, height: 16))
        let icon = NSImageView(frame: .zero)
        icon.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(label)
        cell.addSubview(icon)
        let top = label.topAnchor.constraint(equalTo: cell.topAnchor, constant: 4)
        let constraints = [
            label.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 4),
            label.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -2),
            top,
            label.bottomAnchor.constraint(equalTo: cell.bottomAnchor, constant: -4),
            icon.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: -2),
            icon.topAnchor.constraint(equalTo: label.topAnchor, constant: 2),
            icon.widthAnchor.constraint(equalToConstant: 16),
            icon.heightAnchor.constraint(equalToConstant: 16),
        ]
        NSLayoutConstraint.activate(constraints)
        #expect(constraints.allSatisfy { $0.isActive })
        // The nearest view that holds both views holds a constraint; a measure of one view, that view.
        #expect(cell.constraints.count == 6)
        #expect(icon.constraints.count == 2)
        #expect(label.constraints.isEmpty)
        cell.layoutSubtreeIfNeeded()
        #expect(fromTop(label) == NSRect(x: 18, y: 4, width: 180, height: 32))
        #expect(fromTop(icon) == NSRect(x: -2, y: 6, width: 16, height: 16))
        cell.frame.size = NSSize(width: 300, height: 60)
        cell.layoutSubtreeIfNeeded()
        #expect(fromTop(label) == NSRect(x: 18, y: 4, width: 280, height: 52))
        #expect(fromTop(icon) == NSRect(x: -2, y: 6, width: 16, height: 16))
        top.constant = 10
        cell.layoutSubtreeIfNeeded()
        #expect(fromTop(label) == NSRect(x: 18, y: 10, width: 280, height: 46))
        #expect(fromTop(icon) == NSRect(x: -2, y: 12, width: 16, height: 16))
    }

    /// The message of an empty project navigator: centered, at the size its content asks for.
    @Test func aCenteredViewTakesItsIntrinsicSize() {
        let host = NSView(frame: NSRect(x: 0, y: 0, width: 250, height: 300))
        let message = SizedContent(NSSize(width: 90, height: 17))
        host.addSubview(message)
        NSLayoutConstraint.activate([
            message.centerXAnchor.constraint(equalTo: host.centerXAnchor),
            message.centerYAnchor.constraint(equalTo: host.centerYAnchor),
        ])
        host.layoutSubtreeIfNeeded()
        #expect(fromTop(message) == NSRect(x: 80, y: 141, width: 90, height: 17))
    }

    /// The rows of Open Quickly: a hosted view tied by item and attribute to its cell.
    @Test func constraintsByItemAndAttribute() {
        let cell = NSTableCellView(frame: NSRect(x: 0, y: 0, width: 220, height: 30))
        let hosted = SizedContent(NSSize(width: 50, height: 20))
        cell.addSubview(hosted)
        NSLayoutConstraint.activate([
            .init(item: hosted, attribute: .centerY, relatedBy: .equal, toItem: cell, attribute: .centerY,
                  multiplier: 1, constant: 0),
            .init(item: hosted, attribute: .left, relatedBy: .equal, toItem: cell, attribute: .left,
                  multiplier: 1, constant: 0),
            .init(item: hosted, attribute: .right, relatedBy: .equal, toItem: cell, attribute: .right,
                  multiplier: 1, constant: 0),
        ])
        cell.layoutSubtreeIfNeeded()
        #expect(fromTop(hosted) == NSRect(x: 0, y: 5, width: 220, height: 20))
    }

    @Test func boundsAndMultipliersHold() {
        let host = NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
        let box = SizedContent(NSSize(width: 30, height: 10))
        host.addSubview(box)
        let atLeast = box.widthAnchor.constraint(greaterThanOrEqualToConstant: 60)
        NSLayoutConstraint.activate([
            box.leadingAnchor.constraint(equalTo: host.leadingAnchor, constant: 5),
            box.topAnchor.constraint(equalTo: host.topAnchor, constant: 7),
            atLeast,
            box.heightAnchor.constraint(equalTo: host.heightAnchor, multiplier: 0.5),
        ])
        host.layoutSubtreeIfNeeded()
        #expect(fromTop(box) == NSRect(x: 5, y: 7, width: 60, height: 50))
        atLeast.isActive = false
        host.layoutSubtreeIfNeeded()
        #expect(fromTop(box) == NSRect(x: 5, y: 7, width: 30, height: 50))
        #expect(!atLeast.isActive)
        #expect(host.constraints.count == 3)
        NSLayoutConstraint.deactivate(host.constraints)
        #expect(host.constraints.isEmpty)
    }
}
#endif
