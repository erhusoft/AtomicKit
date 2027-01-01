// SPDX-License-Identifier: Apache-2.0
// What AtomicKit adds to AppKit on both systems, here on macOS over AppKit's own classes: the API that AppKit gives with
// target and action, which Windows cannot have without Objective-C, given with closures. On Windows the same API is in
// AtomicKitPortable.
#if canImport(AppKit)
import AppKit

// MARK: - Color panel

/// Takes the colors that the panel sends to its target and gives them, in sRGB, to a closure.
@MainActor private final class ColorPanelTarget: NSObject {
    static let shared = ColorPanelTarget()
    var onChange: ((NSColor) -> Void)?

    @objc func colorDidChange(_ sender: NSColorPanel) {
        guard let color = sender.color.usingColorSpace(.sRGB) else { return }
        onChange?(color)
    }
}

extension NSColorPanel {
    /// Shows the panel with `initial` and gives `onChange` each color the user picks, in sRGB.
    public func present(initial: NSColor, supportsOpacity: Bool, onChange: @escaping (NSColor) -> Void) {
        let target = ColorPanelTarget.shared
        target.onChange = onChange
        showsAlpha = supportsOpacity
        color = initial
        setTarget(target)
        setAction(#selector(ColorPanelTarget.colorDidChange(_:)))
        orderFront(nil)
    }
}

// MARK: - Popover

extension NSPopover {
    /// The edge of the anchor that the arrow points to, as `SwiftUI.Popover.arrowEdge`: it opens over the anchor for an
    /// arrow to its top or for none, and under it for one to its bottom.
    public enum ArrowEdge: Sendable, Equatable {
        case top
        case bottom
        case leading
        case trailing
    }

    /// What the popover keeps beside what AppKit keeps: the anchor it follows and the watch of the clicks.
    @MainActor private final class Extras {
        weak var anchor: NSView?
        var anchorRect = NSRect.zero
        var clickMonitor: Any?
        var closeObserver: (any NSObjectProtocol)?
    }

    nonisolated(unsafe) private static var extrasKey: UInt8 = 0

    private var extras: Extras {
        if let found = objc_getAssociatedObject(self, &Self.extrasKey) as? Extras { return found }
        let made = Extras()
        objc_setAssociatedObject(self, &Self.extrasKey, made, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return made
    }

    /// The view it shows, in a view controller of its own.
    public var contentView: NSView? {
        get { contentViewController?.view }
        set {
            guard let newValue else { return contentViewController = nil }
            let controller = contentViewController ?? NSViewController()
            controller.view = newValue
            contentViewController = controller
        }
    }

    /// Shows it beside `rect` of `view`, a rect with its origin at the top left as the views of AtomicUI give it, with
    /// its arrow pointing at the edge of the anchor that `arrowEdge` names. While it is shown it only follows the rect.
    /// A transient one also closes when the pointer is pressed anywhere else, even inside the view that presents it,
    /// where AppKit would let it keep the focus.
    public func show(relativeTo rect: NSRect, of view: NSView, arrowEdge: ArrowEdge?) {
        let edge: NSRectEdge = switch arrowEdge {
        case .top, .none: .maxY
        case .bottom: .minY
        case .leading: .minX
        case .trailing: .maxX
        }
        let y = view.isFlipped ? rect.origin.y : view.bounds.maxY - rect.origin.y - rect.size.height
        let anchorRect = NSRect(x: rect.origin.x, y: y, width: rect.size.width, height: rect.size.height)
        let extras = extras
        extras.anchor = view
        extras.anchorRect = anchorRect
        guard !isShown else { return }
        // What it shows is measured for the size it asks for before the popover puts it in its window.
        if let content = contentView, content.superview == nil { content.setFrameSize(contentSize) }
        show(relativeTo: anchorRect, of: view, preferredEdge: Self.edge(edge, in: view))
        if behavior == .transient { watchClicks() }
    }

    /// The edge as AppKit reads it, in the coordinates of the view: in a flipped one the vertical edges swap.
    private static func edge(_ edge: NSRectEdge, in view: NSView) -> NSRectEdge {
        guard view.isFlipped else { return edge }
        switch edge {
        case .minY: return .maxY
        case .maxY: return .minY
        default: return edge
        }
    }

    private func watchClicks() {
        let extras = extras
        guard extras.clickMonitor == nil else { return }
        extras.clickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) {
            [weak self] event in
            MainActor.assumeIsolated { self?.closeIfOutside(event) }
            return event
        }
        extras.closeObserver = NotificationCenter.default.addObserver(
            forName: NSPopover.didCloseNotification, object: self, queue: nil
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.stopWatchingClicks() }
        }
    }

    private func closeIfOutside(_ event: NSEvent) {
        guard isShown, let panel = contentView?.window, event.window !== panel else { return }
        // The click on the anchor is left to it, so that a button with a toggle binding closes the popover once.
        let extras = extras
        if let anchor = extras.anchor, let window = anchor.window, event.window === window,
           extras.anchorRect.contains(anchor.convert(event.locationInWindow, from: nil)) {
            return
        }
        performClose(nil)
    }

    private func stopWatchingClicks() {
        let extras = extras
        if let monitor = extras.clickMonitor { NSEvent.removeMonitor(monitor) }
        if let observer = extras.closeObserver { NotificationCenter.default.removeObserver(observer) }
        extras.clickMonitor = nil
        extras.closeObserver = nil
    }
}
// MARK: - Status item

extension NSStatusItem {
    @MainActor private final class ActionTarget: NSObject {
        var handler: (() -> Void)?
        @objc func trigger(_ sender: Any?) { handler?() }
    }

    nonisolated(unsafe) private static var actionKey: UInt8 = 0

    /// What runs when its button is clicked, as the target and action of the button do.
    @MainActor public var onAction: (() -> Void)? {
        get { (objc_getAssociatedObject(self, &Self.actionKey) as? ActionTarget)?.handler }
        set {
            let target = (objc_getAssociatedObject(self, &Self.actionKey) as? ActionTarget) ?? ActionTarget()
            target.handler = newValue
            objc_setAssociatedObject(self, &Self.actionKey, target, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            button?.target = target
            button?.action = #selector(ActionTarget.trigger(_:))
        }
    }
}
#endif

// MARK: - Display link

#if canImport(AppKit)
/// Takes the calls of a display link and gives them to a closure.
@MainActor private final class DisplayLinkTarget: NSObject {
    let handler: (CADisplayLink) -> Void
    init(_ handler: @escaping (CADisplayLink) -> Void) { self.handler = handler }
    @objc func tick(_ link: CADisplayLink) { handler(link) }
}

extension NSView {
    /// A display link that calls `handler` at each refresh of the screen of the view: AppKit's
    /// `displayLink(target:selector:)`, with a closure, as on Windows. Add it to the main run loop for it to fire.
    public func displayLink(_ handler: @escaping @MainActor (CADisplayLink) -> Void) -> CADisplayLink {
        // The link keeps its target until it is invalidated.
        displayLink(target: DisplayLinkTarget(handler), selector: #selector(DisplayLinkTarget.tick(_:)))
    }
}
#endif
