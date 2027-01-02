#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// A view that hosts the cells of a table row, and draws its selection (`AppKit.NSTableRowView`).
///
/// The table tells it whether it is selected, whether the rows beside it are, and whether the selection shows in the
/// accent color. It draws the selection as macOS 15 does: a rounded rectangle inset 10 points at the sides in the
/// inset and source list styles, the whole row in the others.
open class NSTableRowView: NSView {
    /// The cell views of the row, by column; nil where the delegate gave none.
    var cellViews: [NSView?] = []

    /// The style of the table that holds the row.
    var tableStyle: NSTableView.Style = .inset {
        didSet { if tableStyle != oldValue { needsDisplay = true } }
    }

    /// The disclosure control an outline draws in the row, and where.
    enum Disclosure: Equatable {
        case none
        case collapsed(NSRect)
        case expanded(NSRect)
    }

    /// The disclosure triangle of the row, in an outline.
    var disclosure: Disclosure = .none {
        didSet { if disclosure != oldValue { needsDisplay = true } }
    }

    /// Whether the row is selected (`AppKit.NSTableRowView.isSelected`).
    open var isSelected: Bool = false {
        didSet { if isSelected != oldValue { appearanceDidChange() } }
    }

    /// Whether the selection shows in the accent color, as when the table has the focus of the key window
    /// (`AppKit.NSTableRowView.isEmphasized`).
    open var isEmphasized: Bool = false {
        didSet { if isEmphasized != oldValue { appearanceDidChange() } }
    }

    /// Whether the row above is selected too (`AppKit.NSTableRowView.isPreviousRowSelected`).
    open var isPreviousRowSelected: Bool = false

    /// Whether the row below is selected too (`AppKit.NSTableRowView.isNextRowSelected`).
    open var isNextRowSelected: Bool = false

    /// Whether the row draws as a group row (`AppKit.NSTableRowView.isGroupRowStyle`).
    open var isGroupRowStyle: Bool = false

    /// How the selection is highlighted (`AppKit.NSTableRowView.selectionHighlightStyle`).
    open var selectionHighlightStyle: NSTableView.SelectionHighlightStyle = .regular {
        didSet { if selectionHighlightStyle != oldValue { needsDisplay = true } }
    }

    /// The color behind the row (`AppKit.NSTableRowView.backgroundColor`); clear draws nothing.
    open var backgroundColor: NSColor = .clear {
        didSet { needsDisplay = true }
    }

    /// How what the row holds stands out (`AppKit.NSTableRowView.interiorBackgroundStyle`): emphasized when it is
    /// selected in the accent color.
    open var interiorBackgroundStyle: NSView.BackgroundStyle {
        isSelected && isEmphasized && selectionHighlightStyle != .none ? .emphasized : .normal
    }

    /// The number of columns the row shows (`AppKit.NSTableRowView.numberOfColumns`).
    open var numberOfColumns: Int { cellViews.count }

    /// The cell view of a column (`AppKit.NSTableRowView.view(atColumn:)`).
    open func view(atColumn column: Int) -> Any? {
        guard column >= 0, column < cellViews.count else { return nil }
        return cellViews[column]
    }

    /// Creates the view at the given frame (`AppKit.NSTableRowView.init(frame:)`).
    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    /// Creates a view with a zero frame.
    public convenience init() {
        self.init(frame: .zero)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSTableRowView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    private func appearanceDidChange() {
        let style = interiorBackgroundStyle
        for case let cell as NSTableCellView in cellViews where cell.backgroundStyle != style {
            cell.backgroundStyle = style
        }
        needsDisplay = true
    }

    /// Whether the window shows the dark look.
    private var isDark: Bool {
        #if os(Windows)
        return window?.isDark ?? false
        #else
        return false
        #endif
    }

    /// Where the selection is drawn: the row inset at the sides in the inset and source list styles, the whole row in
    /// the others.
    var selectionRect: NSRect {
        let place = NSRect(origin: .zero, size: frame.size)
        switch tableStyle {
        case .inset, .automatic, .sourceList:
            return NSRect(x: 10, y: 0, width: max(0, place.width - 20), height: place.height)
        case .fullWidth, .plain:
            return place
        }
    }

    /// The color of the selection, as macOS 15 draws it: the accent color when emphasized, gray otherwise.
    var selectionColor: NSColor {
        switch (isEmphasized, selectionHighlightStyle == .sourceList, isDark) {
        case (true, false, false): return NSColor(red: 53 / 255, green: 122 / 255, blue: 225 / 255)
        case (true, false, true): return NSColor(red: 46 / 255, green: 111 / 255, blue: 212 / 255)
        case (true, true, false): return NSColor(red: 82 / 255, green: 150 / 255, blue: 237 / 255)
        case (true, true, true): return NSColor(red: 46 / 255, green: 111 / 255, blue: 212 / 255)
        case (false, false, false): return NSColor(red: 227 / 255, green: 227 / 255, blue: 227 / 255)
        case (false, true, false): return NSColor(red: 222 / 255, green: 222 / 255, blue: 222 / 255)
        case (false, _, true): return NSColor(red: 88 / 255, green: 88 / 255, blue: 88 / 255)
        }
    }

    /// Paints the background color of the row (`AppKit.NSTableRowView.drawBackground(in:)`).
    open func drawBackground(in dirtyRect: NSRect) {
        guard backgroundColor.alphaComponent > 0, let context = drawingContext else { return }
        context.setFillColor(backgroundColor.cgColor)
        context.fill(NSRect(origin: .zero, size: frame.size))
    }

    /// Paints the selection (`AppKit.NSTableRowView.drawSelection(in:)`): rounded with a radius of 5 in the inset
    /// and source list styles, each row on its own even when the rows beside it are selected too.
    open func drawSelection(in dirtyRect: NSRect) {
        guard let context = drawingContext else { return }
        context.setFillColor(selectionColor.cgColor)
        switch tableStyle {
        case .inset, .automatic, .sourceList: context.fillRoundedRect(in: selectionRect, cornerRadius: 5)
        case .fullWidth, .plain: context.fill(selectionRect)
        }
    }

    /// Draws the disclosure chevron of an outline row: pointing right when collapsed, down when expanded, in the
    /// color of secondary labels, or white on an emphasized selection.
    func drawDisclosure() {
        guard let context = drawingContext else { return }
        let rect: NSRect, expanded: Bool
        switch disclosure {
        case .none: return
        case .collapsed(let place): rect = place; expanded = false
        case .expanded(let place): rect = place; expanded = true
        }
        let color: NSColor = interiorBackgroundStyle == .emphasized
            ? .white
            : (isDark ? NSColor(red: 1, green: 1, blue: 1, alpha: 0.55) : NSColor(red: 0, green: 0, blue: 0, alpha: 0.5))
        // The chevron of the Mac in its 13-point box: 4 wide and 7 tall pointing right, 8 wide and 4 tall pointing down.
        let x = rect.minX, midY = rect.midY
        let path = CGPath()
        if expanded {
            path.move(to: CGPoint(x: x + 2.5, y: midY - 1.5))
            path.addLine(to: CGPoint(x: x + 6.5, y: midY + 2.5))
            path.addLine(to: CGPoint(x: x + 10.5, y: midY - 1.5))
        } else {
            path.move(to: CGPoint(x: x + 5.5, y: midY - 4.5))
            path.addLine(to: CGPoint(x: x + 9.5, y: midY - 0.5))
            path.addLine(to: CGPoint(x: x + 5.5, y: midY + 3.5))
        }
        context.setStrokeColor(color.cgColor)
        context.setLineWidth(1.5)
        context.strokePath(path)
    }

    open override func draw(_ dirtyRect: NSRect) {
        drawBackground(in: dirtyRect)
        if isSelected, selectionHighlightStyle != .none { drawSelection(in: dirtyRect) }
        drawDisclosure()
    }
}
#endif
