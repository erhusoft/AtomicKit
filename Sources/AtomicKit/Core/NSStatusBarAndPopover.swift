import Foundation
import AtomicGraphics
#if canImport(AppKit)
import AppKit
#endif

// MARK: - NSStatusItem & NSStatusBar

/// Lightweight button facade for `NSStatusItem.button`.
@MainActor @preconcurrency
public final class NSStatusBarButton {
    public var title: String = ""
    public var image: NSImage?

    public init() {}
}

/// An individual element displayed in the system menu bar (`AppKit.NSStatusItem`).
@MainActor @preconcurrency
open class NSStatusItem {
    public static let variableLength: Double = -1.0
    public static let squareLength: Double = -2.0

    public var length: Double
    public let isHeadless: Bool
    public let button: NSStatusBarButton? = NSStatusBarButton()
    public var title: String = "" {
        didSet {
            button?.title = title
            syncNativeButton()
        }
    }
    public var symbolName: String? {
        didSet {
            button?.image = symbolName.flatMap { NSImage(systemSymbolName: $0, pointSize: 16) }
            syncNativeButton()
        }
    }
    public var onAction: (() -> Void)?

    #if canImport(AppKit)
    fileprivate var nativeItem: AppKit.NSStatusItem?
    private var actionTarget: _StatusItemActionTarget?
    #endif

    public init(length: Double = NSStatusItem.variableLength, headless: Bool = false) {
        self.length = length
        self.isHeadless = headless
        #if canImport(AppKit)
        if !headless {
            let nativeLength: CoreFoundation.CGFloat = length == Self.variableLength
                ? AppKit.NSStatusItem.variableLength
                : (length == Self.squareLength ? AppKit.NSStatusItem.squareLength : CoreFoundation.CGFloat(length))
            let item = AppKit.NSStatusBar.system.statusItem(withLength: nativeLength)
            let target = _StatusItemActionTarget { [weak self] in
                self?.onAction?()
            }
            item.button?.target = target
            item.button?.action = #selector(_StatusItemActionTarget.trigger(_:))
            self.nativeItem = item
            self.actionTarget = target
        }
        #endif
    }

    /// Configures the status item button with an optional SF Symbol name and fallback title.
    public func configureButton(title: String, systemImage: String?) {
        self.title = title
        self.symbolName = systemImage
        syncNativeButton()
    }

    /// Simulates clicking the status item (useful in headless tests).
    public func triggerAction() {
        onAction?()
    }

    private func syncNativeButton() {
        #if canImport(AppKit)
        guard let button = nativeItem?.button else { return }
        if let symbolName,
           let image = AppKit.NSImage(systemSymbolName: symbolName, accessibilityDescription: title) {
            image.isTemplate = true
            button.image = image
            button.title = ""
        } else {
            button.image = nil
            button.title = title
        }
        #endif
    }

    #if canImport(AppKit)
    /// Makes the item as wide as what is drawn in it.
    public func setNativeLength(_ length: Double) {
        self.length = length
        nativeItem?.length = length
    }

    public var nativeButtonView: AppKit.NSView? {
        nativeItem?.button
    }
    #endif
}

#if canImport(AppKit)
@MainActor
private final class _StatusItemActionTarget: NSObject {
    let handler: () -> Void
    init(_ handler: @escaping () -> Void) {
        self.handler = handler
        super.init()
    }

    @objc func trigger(_ sender: Any?) {
        handler()
    }
}
#endif

/// An object that manages a collection of status items displayed within the system menu bar (`AppKit.NSStatusBar`).
@MainActor @preconcurrency
open class NSStatusBar {
    public static let system = NSStatusBar()

    public var isHeadless: Bool = false
    public private(set) var items: [NSStatusItem] = []

    public init(headless: Bool = false) {
        self.isHeadless = headless
    }

    open func statusItem(withLength length: Double) -> NSStatusItem {
        let item = NSStatusItem(length: length, headless: isHeadless)
        items.append(item)
        return item
    }

    open func removeStatusItem(_ item: NSStatusItem) {
        #if canImport(AppKit)
        if let native = item.nativeItem {
            AppKit.NSStatusBar.system.removeStatusItem(native)
            item.nativeItem = nil
        }
        #endif
        items.removeAll { $0 === item }
    }
}

// MARK: - NSPopover

/// A means to display additional content related to existing content on the screen (`AppKit.NSPopover`).
@MainActor @preconcurrency
open class NSPopover {
    public enum Behavior: Int, Sendable, Equatable {
        case applicationDefined = 0
        case transient = 1
        case semitransient = 2
    }

    public enum Edge: Int, Sendable, Equatable {
        case minX = 0
        case minY = 1
        case maxX = 2
        case maxY = 3
    }

    public let isHeadless: Bool
    public var contentSize: NSSize = NSSize(width: 240, height: 180) {
        didSet {
            syncNativePopover()
            #if os(Windows)
            if isShown, contentSize != oldValue { windowsPlace() }
            #endif
        }
    }
    public var behavior: Behavior = .applicationDefined {
        didSet { syncNativePopover() }
    }
    public var contentViewController: NSViewController?
    /// Optional bridged native view (e.g. `NSHostingView`) to host directly inside the popover on macOS.
    public var contentView: AnyObject? {
        didSet {
            syncNativePopover()
            #if os(Windows)
            windowsUpdateContent()
            #endif
        }
    }
    public internal(set) var isShown: Bool = false

    #if os(Windows)
    /// Told when it closes.
    public weak var delegate: (any NSPopoverDelegate)?
    /// The look of what it shows, or `nil` to follow the one of Windows.
    public var appearance: NSAppearance? {
        didSet { windowsWindow?.appearance = appearance }
    }
    /// The window it is shown in, without frame and see-through but for its bubble.
    var windowsWindow: NSWindow?
    /// The view and the rect of it that it is attached to.
    weak var windowsView: NSView?
    var windowsRect = NSRect(x: 0, y: 0, width: 0, height: 0)
    var windowsEdge: Edge = .maxY
    #endif

    #if canImport(AppKit)
    private var nativePopover: AppKit.NSPopover?
    #endif

    public init(headless: Bool = false) {
        self.isHeadless = headless
    }

    open func show(relativeTo positioningRect: NSRect, of positioningView: AnyObject, preferredEdge: Edge) {
        self.isShown = true
        guard !isHeadless else { return }
        #if canImport(AppKit)
        guard let nsView = positioningView as? AppKit.NSView else { return }
        let native = ensureNativePopover()
        let rect = AppKit.NSRect(
            x: positioningRect.origin.x,
            y: positioningRect.origin.y,
            width: positioningRect.size.width,
            height: positioningRect.size.height
        )
        native.show(relativeTo: rect, of: nsView, preferredEdge: Self.nativeEdge(preferredEdge))
        #elseif os(Windows)
        guard let view = positioningView as? NSView else { return }
        windowsShow(relativeTo: positioningRect, of: view, preferredEdge: preferredEdge)
        #endif
    }

    open func show(relativeTo statusItem: NSStatusItem, preferredEdge: Edge = .minY) {
        self.isShown = true
        guard !isHeadless else { return }
        #if canImport(AppKit)
        guard let button = statusItem.nativeButtonView else { return }
        let native = ensureNativePopover()
        native.show(relativeTo: button.bounds, of: button, preferredEdge: Self.nativeEdge(preferredEdge))
        #endif
    }

    open func performClose(_ sender: Any?) {
        self.isShown = false
        #if canImport(AppKit)
        nativePopover?.performClose(sender)
        #elseif os(Windows)
        windowsClose()
        #endif
    }

    open func close() {
        self.isShown = false
        #if canImport(AppKit)
        nativePopover?.close()
        #elseif os(Windows)
        windowsClose()
        #endif
    }

    private func syncNativePopover() {
        #if canImport(AppKit)
        guard let native = nativePopover else { return }
        native.contentSize = AppKit.NSSize(width: contentSize.width, height: contentSize.height)
        switch behavior {
        case .applicationDefined: native.behavior = .applicationDefined
        case .transient: native.behavior = .transient
        case .semitransient: native.behavior = .semitransient
        }
        if let nsView = contentView as? AppKit.NSView {
            let controller = native.contentViewController ?? AppKit.NSViewController()
            controller.view = nsView
            native.contentViewController = controller
        }
        #endif
    }

    #if canImport(AppKit)
    private func ensureNativePopover() -> AppKit.NSPopover {
        if let nativePopover {
            syncNativePopover()
            return nativePopover
        }
        let native = AppKit.NSPopover()
        self.nativePopover = native
        syncNativePopover()
        return native
    }

    private static func nativeEdge(_ edge: Edge) -> NSRectEdge {
        switch edge {
        case .minX: return .minX
        case .minY: return .minY
        case .maxX: return .maxX
        case .maxY: return .maxY
        }
    }
    #endif
}
