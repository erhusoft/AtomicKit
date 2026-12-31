#if os(Windows)
import AtomicKitPortable
import AtomicGraphics
import AtomicText
import Foundation
import WinSDK

/// The toolbar of a window on Windows, matching macOS toolbar styles (`.unified`, `.unifiedCompact`, `.expanded`,
/// and `.automatic`): works both over a split view (`isTitlebarOverContent == true`) and on normal windows.
@MainActor final class WindowsToolbarLayout {
    /// Standard heights matching macOS AppKit toolbar styles.
    static let height = 52.0
    static let compactHeight = 38.0
    static let expandedTopHeight = 28.0
    static let expandedBottomHeight = 36.0
    static let expandedHeight = expandedTopHeight + expandedBottomHeight
    /// Where the items of the first column begin, after the traffic light buttons (single-row styles).
    static let leading = 84.0
    /// Between two items, after a divider, and before the end of the window.
    static let spacing = 8.0, padding = 12.0
    /// The width of a fixed space.
    static let fixedSpace = 8.0
    /// The title sizes for unified, compact, and expanded styles.
    static let titleSize = 15.0, compactTitleSize = 13.0, expandedTitleSize = 13.0
    static let subtitleSize = 11.0
    static let titleWeight = 700.0, expandedTitleWeight = 600.0

    struct Placed {
        let view: NSView
        let frame: NSRect
    }

    struct DrawnText {
        let line: DWTextLayout
        let x: Double
        let y: Double
        let isMuted: Bool
    }

    /// The items with a view, where they go.
    private(set) var placed: [Placed] = []
    /// The title and optional subtitle lines to draw.
    private(set) var texts: [DrawnText] = []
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

    /// Places the items and the title/subtitle for the window as it is now.
    func layout(_ window: NSWindow) {
        placed = []
        texts = []
        // The separators follow the dividers of the split view they track, as in AppKit, or those the window was told of.
        let tracked = window.toolbar?.items.lazy.compactMap { ($0 as? NSTrackingSeparatorToolbarItem)?.splitView as? NSSplitView }.first
        let dividers = tracked?.dividersInWindow ?? self.dividers
        guard window.showsToolbar || window.isTitlebarOverContent else { return }
        let width = window.frame.size.width
        let barH = window.effectiveToolbarHeight
        let isExpanded = window.toolbarStyle == .expanded
        let isCompact = window.toolbarStyle == .unifiedCompact
        let shownTitle = window.titleVisibility == .visible && !window.title.isEmpty ? window.title : nil
        let shownSubtitle = shownTitle != nil && !window.subtitle.isEmpty ? window.subtitle : nil
        let centered = window.toolbar?.centeredItemIdentifiers ?? []

        if isExpanded {
            // Top row (0 .. expandedTopHeight): centered title ("Title" or "Title – Subtitle").
            if let shownTitle {
                let combined = shownSubtitle.map { "\(shownTitle) – \($0)" } ?? shownTitle
                // In a split view with a visible sidebar, center over content+detail; otherwise center over the full bar.
                let sidebarEdge = dividers.first.flatMap { $0 > 0 ? $0 : nil }
                let regionStart = sidebarEdge.map { $0 + Self.padding } ?? Self.leading
                let regionEnd = sidebarEdge != nil ? width - Self.padding : width - Self.leading
                let maxW = max(0, regionEnd - regionStart)
                if maxW >= 24, let line = cachedLine(combined, size: Self.expandedTitleSize, weight: Self.expandedTitleWeight, width: maxW) {
                    let x = (regionStart + (maxW - line.size.width) / 2).rounded()
                    let y = ((Self.expandedTopHeight - line.size.height) / 2 - 0.5).rounded()
                    texts.append(DrawnText(line: line, x: x, y: y, isMuted: false))
                }
            }
            // Bottom row (expandedTopHeight .. barH): toolbar items start at padding (12pt), aligned to the left.
            var parts: [(start: Double, divider: Double?, items: [NSToolbarItem])] = [(Self.padding, nil, [])]
            for item in window.toolbar?.items ?? [] {
                if let separator = item as? NSTrackingSeparatorToolbarItem {
                    let x = dividers.indices.contains(separator.dividerIndex) ? dividers[separator.dividerIndex] : parts[parts.count - 1].start
                    parts.append((max(x + Self.padding, Self.padding), x, []))
                } else {
                    parts[parts.count - 1].items.append(item)
                }
            }
            for (index, part) in parts.enumerated() {
                let isLast = index == parts.count - 1
                let end = isLast ? width - Self.padding : (parts[index + 1].divider ?? width) - Self.padding
                place(part.items, from: part.start, to: end, rowTop: Self.expandedTopHeight, rowHeight: Self.expandedBottomHeight,
                      title: nil, subtitle: nil, isCompact: false, centered: centered)
            }
        } else {
            // Single-row toolbar (.automatic, .unified, .unifiedCompact).
            var parts: [(start: Double, divider: Double?, items: [NSToolbarItem])] = [(Self.leading, nil, [])]
            for item in window.toolbar?.items ?? [] {
                if let separator = item as? NSTrackingSeparatorToolbarItem {
                    let x = dividers.indices.contains(separator.dividerIndex) ? dividers[separator.dividerIndex] : parts[parts.count - 1].start
                    parts.append((max(x + Self.padding, Self.leading), x, []))
                } else {
                    parts[parts.count - 1].items.append(item)
                }
            }
            for (index, part) in parts.enumerated() {
                let isLast = index == parts.count - 1
                let end = isLast ? width - Self.padding : (parts[index + 1].divider ?? width) - Self.padding
                place(part.items, from: part.start, to: end, rowTop: 0, rowHeight: barH,
                      title: isLast ? shownTitle : nil, subtitle: isLast ? shownSubtitle : nil,
                      isCompact: isCompact, centered: centered)
            }
        }

        var accessoryY = barH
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

    private func place(_ items: [NSToolbarItem], from start: Double, to end: Double,
                       rowTop: Double, rowHeight: Double,
                       title text: String?, subtitle subtext: String?,
                       isCompact: Bool, centered: Set<NSToolbarItem.Identifier>) {
        func piece(_ item: NSToolbarItem) -> Piece? {
            if item.itemIdentifier == .flexibleSpace { return .flexible }
            if item.itemIdentifier == .space { return .space }
            return (item.view as? NSView).map(Piece.view)
        }
        func isFlexible(_ piece: Piece) -> Bool { if case .flexible = piece { true } else { false } }
        let titleFontSize = (isCompact || subtext != nil) ? Self.compactTitleSize : Self.titleSize
        let line = text.flatMap { cachedLine($0, size: titleFontSize, weight: Self.titleWeight, width: nil) }
        let subLine = subtext.flatMap { cachedLine($0, size: Self.subtitleSize, weight: 400, width: nil) }
        let naturalTitleWidth = max(line?.size.width ?? 0, subLine?.size.width ?? 0)

        func length(_ piece: Piece) -> Double {
            switch piece {
            case .view(let view): view.frame.size.width
            case .space: Self.fixedSpace
            case .flexible: 0
            case .title: naturalTitleWidth
            }
        }
        func emit(_ piece: Piece, at x: Double, titleWidth: Double) -> Double {
            switch piece {
            case .view(let view):
                let size = view.frame.size
                let frame = NSRect(x: x.rounded(), y: (rowTop + (rowHeight - size.height) / 2).rounded(), width: size.width, height: size.height)
                view.frame = frame
                placed.append(Placed(view: view, frame: frame))
                return x + size.width
            case .space:
                return x + Self.fixedSpace
            case .title:
                guard let text, titleWidth >= 24 else { return x + titleWidth }
                let shownMain = titleWidth < (line?.size.width ?? 0)
                    ? cachedLine(text, size: titleFontSize, weight: Self.titleWeight, width: titleWidth)
                    : line
                if let subtext, let shownMain {
                    let shownSub = titleWidth < (subLine?.size.width ?? 0)
                        ? cachedLine(subtext, size: Self.subtitleSize, weight: 400, width: titleWidth)
                        : subLine
                    let gap = 1.0
                    let totalH = shownMain.size.height + (shownSub.map { gap + $0.size.height } ?? 0)
                    let topY = (rowTop + (rowHeight - totalH) / 2 - 0.5).rounded()
                    texts.append(DrawnText(line: shownMain, x: x.rounded(), y: topY, isMuted: false))
                    if let shownSub {
                        texts.append(DrawnText(line: shownSub, x: x.rounded(), y: (topY + shownMain.size.height + gap).rounded(), isMuted: true))
                    }
                } else if let shownMain {
                    texts.append(DrawnText(line: shownMain, x: x.rounded(), y: (rowTop + (rowHeight - shownMain.size.height) / 2 - 0.5).rounded(), isMuted: false))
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
            var titleWidth = naturalTitleWidth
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
        var titleWidth = naturalTitleWidth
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

    /// Cached text layout ending in an ellipsis when wider than `width`.
    private func cachedLine(_ text: String, size: Double, weight: Double, width: Double?) -> DWTextLayout? {
        let key = "\(Int(size))|\(Int(weight))|\(width.map { String(Int($0)) } ?? "u")|\(text)"
        if let line = titleLines[key] { return line }
        if titleLines.count > 32 { titleLines = [:] }
        let line = WindowsPainter.line(text, size: size, weight: weight, width: width)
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
    package var toolbarDividers: [Double] {
        get { toolbarLayout.dividers }
        set {
            guard newValue != toolbarLayout.dividers else { return }
            toolbarLayout.dividers = newValue
            toolbarItemsDidChange()
        }
    }

    /// The items of the toolbar, or their sizes, changed: it is placed and drawn again.
    package func toolbarItemsDidChange() {
        if let hwnd { InvalidateRect(hwnd, nil, false) }
    }

    /// Accessory views displayed below the toolbar (for `ToolbarItemPlacement.accessoryBar`).
    package var toolbarAccessoryViews: [NSView] {
        get { toolbarLayout.accessoryViews }
        set {
            toolbarLayout.accessoryViews = newValue
            placeContent()
            toolbarItemsDidChange()
        }
    }

    /// Whether the window currently displays a toolbar (in either over-content or normal mode).
    var showsToolbar: Bool { hasOwnTitlebar && (toolbar != nil || !toolbarLayout.accessoryViews.isEmpty) }

    /// The height of the titlebar / toolbar strip for the current `toolbarStyle`.
    package var effectiveToolbarHeight: Double {
        guard hasOwnTitlebar else { return 0 }
        guard showsToolbar || isTitlebarOverContent else { return Self.titlebarHeight }
        switch toolbarStyle {
        case .unifiedCompact: return WindowsToolbarLayout.compactHeight
        case .expanded: return WindowsToolbarLayout.expandedHeight
        case .automatic, .unified, .preference: return WindowsToolbarLayout.height
        }
    }

    /// Total top chrome height reserved above `contentView` when `!isTitlebarOverContent`.
    var reservedTopHeight: Double {
        guard reservesTitlebar else { return 0 }
        return effectiveToolbarHeight + accessoriesHeight
    }

    /// The height of the bars under the toolbar.
    var accessoriesHeight: Double {
        toolbarLayout.accessoryViews.reduce(0.0) { $0 + max(24.0, $1.frame.size.height) }
    }

    /// Left X coordinate of the first (close) traffic light circle.
    var trafficLightX: Double {
        guard showsToolbar || isTitlebarOverContent else { return 14.0 }
        switch toolbarStyle {
        case .expanded, .unifiedCompact: return 14.0
        case .automatic, .unified, .preference: return 20.0
        }
    }

    /// Top Y coordinate of the 13pt traffic light circles.
    var trafficLightY: Double {
        guard showsToolbar || isTitlebarOverContent else { return 12.5 }
        switch toolbarStyle {
        case .expanded: return 7.5
        case .unifiedCompact: return 12.5
        case .automatic, .unified, .preference: return 19.5
        }
    }

    /// Vertical strip height that belongs to the traffic light buttons.
    var trafficLightStripHeight: Double {
        if (showsToolbar || isTitlebarOverContent), toolbarStyle == .expanded {
            return WindowsToolbarLayout.expandedTopHeight
        }
        return effectiveToolbarHeight
    }

    /// Draws the items of the toolbar and its title/subtitle.
    func paintToolbar(in target: any D2DRenderTargetBackend, dirtyRect: NSRect) {
        toolbarLayout.layout(self)
        guard showsToolbar || isTitlebarOverContent else { return }
        if showsToolbar {
            for item in toolbarLayout.placed { item.view.display(dirtyRect, in: target) }
        }
        guard !toolbarLayout.texts.isEmpty else { return }
        let isDark = isDark, isActive = isActive
        let paintW = frame.size.width.rounded(.down)
        let paintH = effectiveToolbarHeight
        toolbarLayout.painter.paint(target, size: NSSize(width: paintW, height: paintH)) {
            for entry in toolbarLayout.texts {
                let alpha = entry.isMuted ? (isActive ? 0.55 : 0.3) : (isActive ? 0.85 : 0.4)
                toolbarLayout.painter.draw(entry.line, x: entry.x, y: entry.y, .init(gray: isDark ? 1 : 0, alpha))
            }
        }
    }

    /// The item of the toolbar at `point` of the window.
    func toolbarView(at point: NSPoint) -> NSView? {
        showsToolbar ? toolbarLayout.view(at: point) : nil
    }

    /// Whether `point` is on the toolbar but on none of its items: there it moves the window, as the title bar does.
    func isToolbarBackground(_ point: NSPoint) -> Bool {
        showsToolbar && point.y < effectiveToolbarHeight && toolbarView(at: point) == nil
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

    /// Tells the views of the toolbar that the window changed between light and dark, or active and inactive.
    func toolbarAppearanceDidChange() {
        for item in toolbarLayout.placed {
            item.view.needsDisplay = true
        }
    }
}
#endif
