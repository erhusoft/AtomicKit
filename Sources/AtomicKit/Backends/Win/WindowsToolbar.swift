#if os(Windows)
import AtomicGraphics
import AtomicText
import Foundation
import WinSDK

/// The toolbar of a window whose title bar is over its content, as the unified toolbar of the Mac: the items of each
/// column of the split view under it begin over that column, after the divider they follow; in the last column the title
/// comes after the items that navigate, and the other items go to the end. The items are views that draw themselves; here
/// they are placed, the title is drawn, and the events over them are handed to them.
@MainActor final class WindowsToolbarLayout {
    /// The height of the bar, that of the unified toolbar of the Mac.
    static let height = 52.0
    /// Where the items of the first column begin, after the buttons of the window.
    static let leading = 78.0
    /// Between two items, after a divider, and before the end of the window.
    static let spacing = 8.0, padding = 12.0
    /// The width of a fixed space.
    static let fixedSpace = 8.0
    /// The title, as that of the unified toolbar of the Mac.
    static let titleSize = 15.0, titleWeight = 700.0

    struct Placed {
        let view: NSView
        let frame: NSRect
    }

    /// The items with a view, where they go.
    private(set) var placed: [Placed] = []
    /// Where the title goes, and its line, when it shows.
    private(set) var title: (line: DWTextLayout, x: Double, y: Double)?
    /// Where the dividers of the split view under the bar are, from the left of the window.
    var dividers: [Double] = []
    /// Accessory views shown directly underneath the toolbar, spanning the window width.
    var accessoryViews: [NSView] = []
    /// The item a press began on, which gets the events until it ends.
    weak var captured: NSView?
    /// The item under the pointer.
    weak var hovered: NSView?
    let painter = WindowsPainter()
    private var titleLines: [String: DWTextLayout] = [:]

    private enum Piece {
        case view(NSView), space, flexible, title
    }

    /// Places the items and the title for the window as it is now.
    func layout(_ window: NSWindow) {
        placed = []
        title = nil
        guard window.isTitlebarOverContent else { return }
        let width = window.frame.size.width
        // The parts of the bar, each one over a column: a separator begins the next one at its divider.
        var parts: [(start: Double, divider: Double?, items: [NSToolbarItem])] = [(Self.leading, nil, [])]
        for item in window.toolbar?.items ?? [] {
            if let separator = item as? NSTrackingSeparatorToolbarItem {
                let x = dividers.indices.contains(separator.dividerIndex) ? dividers[separator.dividerIndex] : parts[parts.count - 1].start
                parts.append((max(x + Self.padding, Self.leading), x, []))
            } else {
                parts[parts.count - 1].items.append(item)
            }
        }
        let shownTitle = window.titleVisibility == .visible && !window.title.isEmpty ? window.title : nil
        let centered = window.toolbar?.centeredItemIdentifiers ?? []
        for (index, part) in parts.enumerated() {
            let isLast = index == parts.count - 1
            let end = isLast ? width - Self.padding : (parts[index + 1].divider ?? width) - Self.padding
            place(part.items, from: part.start, to: end, title: isLast ? shownTitle : nil, centered: centered)
        }
        var accessoryY = Self.height
        for view in accessoryViews {
            let h = max(24, view.frame.size.height)
            let frame = NSRect(x: 0, y: accessoryY.rounded(), width: width, height: h.rounded())
            view.frame = frame
            placed.append(Placed(view: view, frame: frame))
            accessoryY += h
        }
        // Once placed, the views are in the window: they draw in it and take its look.
        for item in placed where item.view.window !== window {
            item.view.window = window
            item.view.viewDidMoveToWindow()
        }
    }

    private func place(_ items: [NSToolbarItem], from start: Double, to end: Double, title text: String?,
                       centered: Set<NSToolbarItem.Identifier>) {
        func piece(_ item: NSToolbarItem) -> Piece? {
            if item.itemIdentifier == .flexibleSpace { return .flexible }
            if item.itemIdentifier == .space { return .space }
            return (item.view as? NSView).map(Piece.view)
        }
        func isFlexible(_ piece: Piece) -> Bool { if case .flexible = piece { true } else { false } }
        let line = text.flatMap { titleLine($0, width: nil) }
        func length(_ piece: Piece) -> Double {
            switch piece {
            case .view(let view): view.frame.size.width
            case .space: Self.fixedSpace
            case .flexible: 0
            case .title: line?.size.width ?? 0
            }
        }
        func emit(_ piece: Piece, at x: Double, titleWidth: Double) -> Double {
            switch piece {
            case .view(let view):
                let size = view.frame.size
                let frame = NSRect(x: x.rounded(), y: ((Self.height - size.height) / 2).rounded(), width: size.width, height: size.height)
                view.frame = frame
                placed.append(Placed(view: view, frame: frame))
                return x + size.width
            case .space:
                return x + Self.fixedSpace
            case .title:
                if let text, titleWidth >= 24, let shown = titleWidth < (line?.size.width ?? 0) ? titleLine(text, width: titleWidth) : line {
                    title = (shown, x.rounded(), ((Self.height - shown.size.height) / 2 - 0.5).rounded())
                }
                return x + titleWidth
            case .flexible:
                return x
            }
        }

        // Items marked as centered (e.g. principal placement) stay in the middle of the section, clamped between left and right groups.
        let centeredItems = items.filter { !$0.isNavigational && centered.contains($0.itemIdentifier) }
        if !centeredItems.isEmpty {
            var left = items.filter(\.isNavigational).compactMap(piece)
            if text != nil { left.append(.title) }
            let middle = centeredItems.compactMap(piece)
            let right = items.filter { !$0.isNavigational && !centered.contains($0.itemIdentifier) }.compactMap(piece).filter { !isFlexible($0) }

            let middleWidth = middle.reduce(0) { $0 + length($1) } + Double(max(0, middle.count - 1)) * Self.spacing
            let rightWidth = right.reduce(0) { $0 + length($1) } + Double(max(0, right.count - 1)) * Self.spacing
            let rightStart = max(start, end - rightWidth)

            var leftSolid = left.reduce(0) { $0 + length($1) } + Double(max(0, left.count - 1)) * Self.spacing
            let maxLeft = max(0, rightStart - start - middleWidth - (middle.isEmpty ? 0 : Self.spacing) - (right.isEmpty ? 0 : Self.spacing))
            var titleWidth = line?.size.width ?? 0
            if leftSolid > maxLeft, line != nil {
                titleWidth = max(0, titleWidth - (leftSolid - maxLeft))
                leftSolid = maxLeft
            }

            var x = start
            for (index, piece) in left.enumerated() {
                if index > 0 { x += Self.spacing }
                x = emit(piece, at: x, titleWidth: titleWidth)
            }
            let leftEnd = left.isEmpty ? start : x + Self.spacing
            let rightLimit = right.isEmpty ? end : rightStart - Self.spacing
            let idealMidX = ((start + end) - middleWidth) / 2
            var midX = min(max(idealMidX, leftEnd), max(leftEnd, rightLimit - middleWidth))
            for (index, piece) in middle.enumerated() {
                if index > 0 { midX += Self.spacing }
                midX = emit(piece, at: midX, titleWidth: 0)
            }
            var rx = rightStart
            for (index, piece) in right.enumerated() {
                if index > 0 { rx += Self.spacing }
                rx = emit(piece, at: rx, titleWidth: 0)
            }
            return
        }

        // The items that navigate go before the title, and the title pushes the others to the end.
        var pieces = items.filter(\.isNavigational).compactMap(piece)
        var rest = items.filter { !$0.isNavigational }.compactMap(piece)
        if text != nil {
            pieces.append(.title)
            if !rest.contains(where: isFlexible) { rest.insert(.flexible, at: 0) }
        }
        pieces += rest
        let solid = pieces.filter { !isFlexible($0) }
        let used = solid.reduce(0) { $0 + length($1) } + Double(max(0, solid.count - 1)) * Self.spacing
        var room = end - start - used
        // Without room the title gives up what is missing, and goes away when little of it would show.
        var titleWidth = line?.size.width ?? 0
        if room < 0, line != nil {
            titleWidth = max(0, titleWidth + room)
            room = 0
        }
        let flexibles = pieces.filter(isFlexible).count
        let flexible = flexibles > 0 ? max(0, room) / Double(flexibles) : 0
        var x = start, isFirst = true
        for piece in pieces {
            if isFlexible(piece) {
                x += flexible
                continue
            }
            if !isFirst { x += Self.spacing }
            isFirst = false
            x = emit(piece, at: x, titleWidth: titleWidth)
        }
    }

    /// The line of the title, ending in an ellipsis when it is wider than `width`. Kept while the title stays the same.
    private func titleLine(_ text: String, width: Double?) -> DWTextLayout? {
        let key = width.map { "\(Int($0))|\(text)" } ?? text
        if let line = titleLines[key] { return line }
        if titleLines.count > 16 { titleLines = [:] }
        let line = WindowsPainter.line(text, size: Self.titleSize, weight: Self.titleWeight, width: width)
        titleLines[key] = line
        return line
    }

    /// The item at `point` of the window.
    func view(at point: NSPoint) -> NSView? {
        placed.last { item in
            point.x >= item.frame.origin.x && point.x < item.frame.origin.x + item.frame.size.width
                && point.y >= item.frame.origin.y && point.y < item.frame.origin.y + item.frame.size.height
        }?.view
    }
}

extension NSWindow {
    /// Where the dividers of the split view under the toolbar are, from the left of the window: the separators of the
    /// toolbar follow them, as `NSTrackingSeparatorToolbarItem` follows a split view on the Mac.
    public var toolbarDividers: [Double] {
        get { toolbarLayout.dividers }
        set {
            guard newValue != toolbarLayout.dividers else { return }
            toolbarLayout.dividers = newValue
            toolbarItemsDidChange()
        }
    }

    /// The items of the toolbar, or their sizes, changed: it is placed and drawn again.
    public func toolbarItemsDidChange() {
        if let hwnd { InvalidateRect(hwnd, nil, false) }
    }

    /// Accessory views displayed below the toolbar (for `ToolbarItemPlacement.accessoryBar`).
    public var toolbarAccessoryViews: [NSView] {
        get { toolbarLayout.accessoryViews }
        set {
            toolbarLayout.accessoryViews = newValue
            toolbarItemsDidChange()
        }
    }

    /// Whether the toolbar is drawn: only over the content, where the unified toolbar of the Mac would be.
    var showsToolbar: Bool { isTitlebarOverContent && (toolbar != nil || !toolbarLayout.accessoryViews.isEmpty) }

    /// Draws the items of the toolbar and the title, over the content.
    func paintToolbar(in target: any D2DRenderTargetBackend, dirtyRect: NSRect) {
        toolbarLayout.layout(self)
        guard isTitlebarOverContent else { return }
        if showsToolbar {
            for item in toolbarLayout.placed { item.view.draw(dirtyRect) }
        }
        guard let title = toolbarLayout.title else { return }
        let isDark = isDark, isActive = isActive
        toolbarLayout.painter.paint(target, size: NSSize(width: (title.x + title.line.size.width).rounded(.up) + 2, height: WindowsToolbarLayout.height)) {
            toolbarLayout.painter.draw(title.line, x: title.x, y: title.y, .init(gray: isDark ? 1 : 0, isActive ? 0.85 : 0.4))
        }
    }

    /// The item of the toolbar at `point` of the window.
    func toolbarView(at point: NSPoint) -> NSView? {
        showsToolbar ? toolbarLayout.view(at: point) : nil
    }

    /// Whether `point` is on the toolbar but on none of its items: there it moves the window, as the title bar does.
    func isToolbarBackground(_ point: NSPoint) -> Bool {
        showsToolbar && point.y < WindowsToolbarLayout.height && toolbarView(at: point) == nil
    }

    /// The item of the toolbar that takes `event`, or `nil` when the content takes it. A press keeps going to the item it
    /// began on, and moving onto an item or off it tells the view that is left.
    func toolbarTarget(for event: NSEvent) -> NSView? {
        guard showsToolbar else {
            toolbarLayout.captured = nil
            toolbarLayout.hovered = nil
            return nil
        }
        let layout = toolbarLayout
        switch event.type {
        case .leftMouseDown, .rightMouseDown:
            layout.captured = layout.view(at: event.locationInWindow)
            return layout.captured
        case .leftMouseDragged:
            return layout.captured
        case .leftMouseUp:
            defer { layout.captured = nil }
            return layout.captured
        case .mouseMoved, .scrollWheel:
            let view = layout.view(at: event.locationInWindow)
            if event.type == .mouseMoved, view !== layout.hovered {
                let left: NSView? = layout.hovered ?? contentView
                left?.mouseExited(with: NSEvent(type: .mouseExited, location: .zero, timestamp: event.timestamp))
                layout.hovered = view
            }
            return view
        case .mouseExited:
            layout.hovered?.mouseExited(with: event)
            layout.hovered = nil
            return nil
        default:
            return nil
        }
    }

    /// The look of the window changed: the items of the toolbar take it too.
    func toolbarAppearanceDidChange() {
        for item in toolbarLayout.placed { item.view.viewDidChangeEffectiveAppearance() }
    }
}
#endif
