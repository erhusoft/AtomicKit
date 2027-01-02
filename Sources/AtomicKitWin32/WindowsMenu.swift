#if os(Windows)
import AtomicKitPortable
import AtomicGraphics
import AtomicText
import Foundation
import WinSDK

/// An item of a menu drawn as those of the Mac.
public struct WindowsMenuItem {
    public enum Kind: Equatable, Sendable { case action, separator, header }
    public enum Mark: Sendable { case none, on, mixed }
    public var title: String
    public var subtitle = ""
    public var kind = Kind.action
    public var mark = Mark.none
    public var isEnabled = true
    /// The keys that press it, as they are shown.
    public var keys = ""
    public var submenu: [WindowsMenuItem]?
    fileprivate var submenuProvider: (@MainActor () -> [WindowsMenuItem])?
    fileprivate var hasSubmenu: Bool { submenu != nil || submenuProvider != nil }
    public var action: () -> Void

    public init(title: String, action: @escaping () -> Void = {}) {
        self.title = title
        self.action = action
    }
    public static var separator: WindowsMenuItem {
        var item = WindowsMenuItem(title: "")
        item.kind = .separator
        return item
    }
    var isChoosable: Bool { kind == .action && isEnabled }
}

/// A menu with the look of the Mac: the ones of Windows are never shown.
@MainActor public final class WindowsMenu {
    /// Shows a menu with the title of `index` where `point` says, in the coordinates of the window, and waits for it to close.
    public static func popUp(_ items: [WindowsMenuItem], at point: AtomicKitPortable.NSPoint, over index: Int? = nil, minimumWidth: Double = 0, fontSize: Double = 13,
                             in window: NSWindow) {
        guard let owner = window.hwnd, current == nil, !items.isEmpty else { return }
        var corner = POINT(x: LONG(point.x.rounded()), y: LONG(point.y.rounded()))
        ClientToScreen(owner, &corner)
        let menu = WindowsMenu(items, owner: owner, isDark: window.isDark, fontSize: fontSize, minimumWidth: minimumWidth)
        let above = index.map { menu.tops[$0] } ?? 0
        guard menu.open(x: Double(corner.x), y: Double(corner.y) - above, around: nil) else { return }
        menu.highlighted = index.flatMap { items[$0].isChoosable ? $0 : nil }
        current = menu
        let foreground = GetForegroundWindow()
        ReleaseCapture()
        SetCapture(menu.hwnd)
        WindowsEventLoop.run(while: { menu.isOpen && GetForegroundWindow() == foreground }, takes: menu.takes)
        let chosen = menu.chosen
        menu.close()
        ReleaseCapture()
        current = nil
        chosen?()
    }

    private static var current: WindowsMenu?
    private static let padding = 5.0

    private let items: [WindowsMenuItem]
    private let owner: HWND
    private let isDark: Bool
    private let fontSize: Double
    private var rowHeight: Double { (fontSize * 1.7).rounded() }
    private var hasMarks: Bool { items.contains { $0.mark != .none } }
    private let titles: [DWTextLayout?]
    private let subtitles: [DWTextLayout?]
    private let keys: [DWTextLayout?]
    private var tops: [Double] = []
    private var heights: [Double] = []
    private var size = NSSize(width: 0, height: 0)
    private var hwnd: HWND?
    private var target: D2DNativeRenderTarget?
    private let painter = WindowsPainter()
    private var origin = (x: 0.0, y: 0.0)
    private var isOpen = true
    private var chosen: (() -> Void)?
    private var child: (index: Int, menu: WindowsMenu)?
    private var openedAt = WindowsEventLoop.time
    private var hasMoved = false
    private var highlighted: Int? {
        didSet { if highlighted != oldValue, let hwnd { InvalidateRect(hwnd, nil, false) } }
    }

    private init(_ items: [WindowsMenuItem], owner: HWND, isDark: Bool, fontSize: Double, minimumWidth: Double = 0) {
        (self.items, self.owner, self.isDark, self.fontSize) = (items, owner, isDark, fontSize)
        titles = items.map { WindowsPainter.line($0.title, size: $0.kind == .header ? fontSize - 2 : fontSize, weight: $0.kind == .header ? 600 : 400, width: 600) }
        subtitles = items.map { $0.subtitle.isEmpty ? nil : WindowsPainter.line($0.subtitle, size: max(10, fontSize - 2), weight: 400, width: 600) }
        keys = items.map { $0.keys.isEmpty ? nil : WindowsPainter.line($0.keys, size: fontSize) }
        var y = Self.padding
        for (index, item) in items.enumerated() {
            tops.append(y)
            let h: Double = item.kind == .separator ? 11 : (subtitles[index] != nil ? rowHeight + max(12, fontSize) : rowHeight)
            heights.append(h)
            y += h
        }
        let widest = items.indices.map { max(titles[$0]?.size.width ?? 0, subtitles[$0]?.size.width ?? 0) }.max() ?? 0
        let shortcuts = keys.map { $0?.size.width ?? 0 }.max() ?? 0
        let arrow = items.contains(where: \.hasSubmenu) ? 18.0 : 0
        size = NSSize(width: max(minimumWidth, (titleStart + widest + (shortcuts > 0 ? 24 + shortcuts : 0) + arrow + 18).rounded(.up)), height: y + Self.padding)
    }

    private var titleStart: Double { hasMarks ? 26 : 14 }

    // MARK: - Window

    private static let className = Array("AtomicMenuWindow".utf16) + [0]
    private static var isRegistered = false
    private static var opened: [HWND: WindowsMenu] = [:]

    private static func register() {
        guard !isRegistered else { return }
        isRegistered = true
        className.withUnsafeBufferPointer { name in
            var kind = WNDCLASSEXW()
            kind.cbSize = UINT(MemoryLayout<WNDCLASSEXW>.size)
            kind.lpfnWndProc = { hwnd, message, wParam, lParam in
                switch message {
                case UINT(WM_PAINT):
                    var paint = PAINTSTRUCT()
                    BeginPaint(hwnd, &paint)
                    if let hwnd { MainActor.assumeIsolated { WindowsMenu.opened[hwnd]?.paint() } }
                    EndPaint(hwnd, &paint)
                    return 0
                case UINT(WM_ERASEBKGND): return 1
                case UINT(WM_MOUSEACTIVATE): return LRESULT(MA_NOACTIVATE)
                default: return DefWindowProcW(hwnd, message, wParam, lParam)
                }
            }
            kind.hInstance = GetModuleHandleW(nil)
            kind.hCursor = LoadCursorW(nil, UnsafePointer<WCHAR>(bitPattern: 32512))
            kind.lpszClassName = name.baseAddress
            RegisterClassExW(&kind)
        }
    }

    /// Opens at a point of the screen, or at the side of `parent` where there is room.
    private func open(x: Double, y: Double, around parent: WindowsMenu?) -> Bool {
        Self.register()
        var info = MONITORINFO()
        info.cbSize = DWORD(MemoryLayout<MONITORINFO>.size)
        GetMonitorInfoW(MonitorFromPoint(POINT(x: LONG(x), y: LONG(y)), DWORD(MONITOR_DEFAULTTONEAREST)), &info)
        let room = info.rcWork
        var x = x
        if x + size.width > Double(room.right) { x = parent.map { $0.origin.x - size.width + 4 } ?? Double(room.right) - size.width }
        origin = (max(Double(room.left), x.rounded()), max(Double(room.top), min(y.rounded(), Double(room.bottom) - size.height)))
        hwnd = CreateWindowExW(DWORD(WS_EX_TOOLWINDOW | WS_EX_TOPMOST | WS_EX_NOACTIVATE), Self.className, nil, DWORD(bitPattern: Int32(truncatingIfNeeded: 0x8000_0000)),
                               Int32(origin.x), Int32(origin.y), Int32(size.width), Int32(size.height), owner, nil, GetModuleHandleW(nil), nil)
        guard let hwnd else { return false }
        Self.opened[hwnd] = self
        // Round corners, which come with a shadow.
        var corners: DWORD = 2
        DwmSetWindowAttribute(hwnd, 33, &corners, DWORD(MemoryLayout<DWORD>.size))
        target = D2DNativeRenderTarget(hwnd: UnsafeMutableRawPointer(hwnd), size: size)
        ShowWindow(hwnd, SW_SHOWNOACTIVATE)
        paint()
        UpdateWindow(hwnd)
        return true
    }

    private func close() {
        closeChild()
        isOpen = false
        target = nil
        guard let hwnd else { return }
        Self.opened[hwnd] = nil
        self.hwnd = nil
        DestroyWindow(hwnd)
    }

    private func closeChild() {
        child?.menu.close()
        child = nil
    }

    private func paint() {
        guard let target else { return }
        target.beginDraw()
        painter.paint(target, size: size, draw)
        if !target.endDraw(), let hwnd { self.target = D2DNativeRenderTarget(hwnd: UnsafeMutableRawPointer(hwnd), size: size) }
    }

    private func draw() {
        painter.fill(x: 0, y: 0, width: size.width, height: size.height, .init(gray: isDark ? 0.165 : 0.965))
        for (index, item) in items.enumerated() {
            let top = tops[index]
            if item.kind == .separator {
                painter.fill(x: 14, y: top + 5, width: size.width - 28, height: 1, .init(gray: isDark ? 1 : 0, isDark ? 0.15 : 0.12))
                continue
            }
            let h = heights[index]
            let isLit = highlighted == index || child?.index == index
            if isLit { painter.fill(x: Self.padding, y: top, width: size.width - 2 * Self.padding, height: h, radius: 5, isDark ? .init(0.04, 0.518, 1) : .init(0, 0.478, 1)) }
            let base = isLit || isDark ? 1.0 : 0.0
            let ink = WindowsPainter.Color(gray: base, item.kind == .header ? 0.5 : !item.isEnabled ? 0.27 : isLit ? 1 : 0.86), middle = top + h / 2
            if let subtitle = subtitles[index], let title = titles[index] {
                let total = title.size.height + 1 + subtitle.size.height
                let ty = (middle - total / 2).rounded()
                painter.draw(title, x: titleStart, y: ty, ink)
                painter.draw(subtitle, x: titleStart, y: ty + title.size.height + 1, .init(gray: base, !item.isEnabled ? 0.22 : isLit ? 0.85 : 0.5))
            } else if let title = titles[index] {
                painter.draw(title, x: titleStart, y: (middle - title.size.height / 2).rounded(), ink)
            }
            if let keys = keys[index] {
                painter.draw(keys, x: size.width - 14 - keys.size.width, y: (middle - keys.size.height / 2).rounded(), .init(gray: base, isLit ? 1 : 0.35))
            }
            switch item.mark {
            case .none: break
            case .on: painter.lines([(12, middle + 0.5), (15, middle + 4), (20.5, middle - 4)], width: 1.6, ink)
            case .mixed: painter.lines([(12, middle), (20, middle)], width: 1.6, ink)
            }
            if item.hasSubmenu {
                let x = size.width - 15
                painter.lines([(x - 2, middle - 4), (x + 2, middle), (x - 2, middle + 4)], width: 1.5, ink)
            }
        }
    }

    // MARK: - Events

    /// The menu open at a point of the screen, with the item there.
    private func find(x: Double, y: Double) -> (menu: WindowsMenu, index: Int?)? {
        if let found = child?.menu.find(x: x, y: y) { return found }
        let point = (x: x - origin.x, y: y - origin.y)
        guard point.x >= 0, point.y >= 0, point.x < size.width, point.y < size.height else { return nil }
        let index = items.indices.last { tops[$0] <= point.y }
        return (self, index.flatMap { items[$0].isChoosable && point.y < tops[$0] + heights[$0] ? $0 : nil })
    }

    private var deepest: WindowsMenu { child?.menu.deepest ?? self }

    private func openChild(_ index: Int) {
        guard child?.index != index else { return }
        closeChild()
        guard let entries = items[index].submenuProvider?() ?? items[index].submenu, !entries.isEmpty else { return }
        let menu = WindowsMenu(entries, owner: owner, isDark: isDark, fontSize: fontSize)
        if menu.open(x: origin.x + size.width - 4, y: origin.y + tops[index] - Self.padding, around: self) { child = (index, menu) }
    }

    /// What the menu at the root does with the messages while it is open.
    private func takes(_ message: MSG) -> Bool {
        switch Int32(message.message) {
        case WM_MOUSEMOVE, WM_LBUTTONDOWN, WM_LBUTTONUP, WM_RBUTTONDOWN, WM_RBUTTONUP, WM_LBUTTONDBLCLK:
            var point = POINT(x: LONG(Int16(truncatingIfNeeded: message.lParam)), y: LONG(Int16(truncatingIfNeeded: message.lParam >> 16)))
            ClientToScreen(message.hwnd, &point)
            let found = find(x: Double(point.x), y: Double(point.y))
            switch Int32(message.message) {
            case WM_MOUSEMOVE:
                guard let found else {
                    deepest.highlighted = nil
                    return true
                }
                // The first one tells where the pointer already was.
                if found.menu.highlighted != found.index { hasMoved = true }
                found.menu.highlighted = found.index
                if let index = found.index { found.menu.openChild(index) }
            case WM_LBUTTONDOWN, WM_RBUTTONDOWN, WM_LBUTTONDBLCLK:
                if found == nil { isOpen = false }
            default:
                // The click that opened the menu ends over it.
                guard let found, let index = found.index, WindowsEventLoop.time - openedAt > 0.3 || hasMoved else { return true }
                found.menu.press(index, root: self)
            }
            return true
        case WM_NCLBUTTONDOWN, WM_NCRBUTTONDOWN:
            isOpen = false
            return true
        case WM_KEYDOWN, WM_SYSKEYDOWN:
            key(Int32(truncatingIfNeeded: message.wParam))
            return true
        case WM_KEYUP, WM_CHAR, WM_MOUSEWHEEL: return true
        default: return false
        }
    }

    private func press(_ index: Int, root: WindowsMenu) {
        guard items[index].isChoosable else { return }
        guard !items[index].hasSubmenu else { return openChild(index) }
        root.chosen = items[index].action
        root.isOpen = false
    }

    private func key(_ key: Int32) {
        let menu = deepest
        func step(_ by: Int) {
            let count = menu.items.count
            var index = menu.highlighted ?? (by > 0 ? -1 : count)
            for _ in 0..<count {
                index = (index + by + count) % count
                if menu.items[index].isChoosable { return menu.highlighted = index }
            }
        }
        switch key {
        case VK_DOWN: step(1)
        case VK_UP: step(-1)
        case VK_ESCAPE: isOpen = false
        case VK_LEFT:
            var parent = self
            while let next = parent.child, next.menu !== menu { parent = next.menu }
            parent.closeChild()
        case VK_RIGHT:
            guard let index = menu.highlighted else { return }
            menu.openChild(index)
            if let opened = menu.child?.menu { opened.highlighted = opened.items.firstIndex(where: \.isChoosable) }
        case VK_RETURN, VK_SPACE:
            if let index = menu.highlighted { menu.press(index, root: self) }
        default: break
        }
    }
}

extension NSMenu {
    /// Prepares this menu just before the backend presents it.
    @MainActor
    func windowsItems(contextView: NSView) -> [WindowsMenuItem] {
        prepareToOpen(contextView: contextView)
        return items.map { item in
            if item.isSeparatorItem { return .separator }
            var entry = WindowsMenuItem(title: item.title) { [weak self, weak item, weak contextView] in
                guard let self, let item else { return }
                self.performAction(for: item, contextView: contextView)
            }
            if item.isSectionHeader {
                entry.kind = .header
                return entry
            }
            entry.isEnabled = item.isEnabled
            entry.subtitle = item.subtitle ?? ""
            entry.mark = item.state == .on ? .on : item.state == .mixed ? .mixed : .none
            entry.keys = item.shownKeys
            if let submenu = item.submenu {
                entry.submenuProvider = { [weak contextView] in
                    guard let contextView else { return [] }
                    return submenu.windowsItems(contextView: contextView)
                }
            }
            return entry
        }
    }
}

private extension NSMenuItem {
    /// The keys that press the item, as they are written on a keyboard for Windows: Ctrl for Command, Win for Control.
    var shownKeys: String {
        guard let key = keyEquivalent.first else { return "" }
        let flags = keyEquivalentModifierMask
        var parts: [String] = []
        if flags.contains(.command) { parts.append("Ctrl") }
        if flags.contains(.control) { parts.append("Win") }
        if flags.contains(.option) { parts.append("Alt") }
        if flags.contains(.shift) { parts.append("Shift") }
        let names: [Character: String] = ["\r": "Enter", "\u{1B}": "Esc", "\u{7F}": "Backspace", "\u{8}": "Backspace", "\u{F728}": "Del", "\t": "Tab",
                                          " ": "Space", "\u{F700}": "↑", "\u{F701}": "↓", "\u{F702}": "←", "\u{F703}": "→"]
        return (parts + [names[key] ?? key.uppercased()]).joined(separator: "+")
    }
}
#endif
