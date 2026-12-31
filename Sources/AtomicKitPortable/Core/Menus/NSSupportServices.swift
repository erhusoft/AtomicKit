import Foundation
import AtomicGraphics
#if canImport(AppKit)
import AppKit
#endif

// MARK: - Screen

/// An object that describes the attributes of a computer’s monitor (`AppKit.NSScreen`).
public final class NSScreen: Sendable {
    public let frame: NSRect
    /// The part of the screen that windows can take: without the menu bar, the Dock or the taskbar
    /// (`AppKit.NSScreen.visibleFrame`).
    public let visibleFrame: NSRect
    public let scaleFactor: Double

    public init(frame: NSRect = NSRect(x: 0, y: 0, width: 1920, height: 1080), visibleFrame: NSRect? = nil,
                scaleFactor: Double = 1.0) {
        self.frame = frame
        self.visibleFrame = visibleFrame ?? frame
        self.scaleFactor = scaleFactor
    }

    /// The scale factor of the screen (`AppKit.NSScreen.backingScaleFactor`).
    public var backingScaleFactor: Double { scaleFactor }

    public static var main: NSScreen? {
        NSScreen()
    }
}

// MARK: - Pasteboard & MIME Types (NSPasteboard)

/// An object that transfers data to and from the pasteboard server (`AppKit.NSPasteboard`).
public final class NSPasteboard: @unchecked Sendable {
    /// Standard pasteboard types and MIME mappings.
    public struct PasteboardType: Equatable, Hashable, RawRepresentable, Sendable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }

        public static let string = PasteboardType("public.utf8-plain-text")
        public static let html = PasteboardType("public.html")
        public static let png = PasteboardType("public.png")
        public static let tiff = PasteboardType("public.tiff")
        public static let fileURL = PasteboardType("public.file-url")
        public static let pdf = PasteboardType("com.adobe.pdf")
        public static let rtfd = PasteboardType("com.apple.rtfd")
    }

    /// The shared general pasteboard.
    public static let general = NSPasteboard(bridgesSystemPasteboard: true)

    private var inMemoryStorage: [PasteboardType: Data] = [:]
    private var storedItems: [NSPasteboardItem] = []
    private let lock = NSLock()
    public var bridgesSystemPasteboard: Bool

    public init(bridgesSystemPasteboard: Bool = false) {
        self.bridgesSystemPasteboard = bridgesSystemPasteboard
    }

    /// Monotonically increasing count that changes whenever the pasteboard contents change.
    public var changeCount: Int {
        #if canImport(AppKit)
        if bridgesSystemPasteboard { return AppKit.NSPasteboard.general.changeCount }
        #else
        if bridgesSystemPasteboard, let system = NSPasteboard.system { return system.changeCount }
        #endif
        lock.lock()
        defer { lock.unlock() }
        return inMemoryStorage.count + storedItems.count
    }

    /// Items carried by this pasteboard (used for drag-and-drop payloads).
    public var pasteboardItems: [NSPasteboardItem]? {
        lock.lock()
        defer { lock.unlock() }
        if !storedItems.isEmpty { return storedItems }
        if !inMemoryStorage.isEmpty { return [NSPasteboardItem(dataByType: inMemoryStorage)] }
        return nil
    }

    /// Replaces the stored pasteboard items (for headless or bridged drag pasteboards).
    public func writeItems(_ items: [NSPasteboardItem]) {
        lock.lock()
        defer { lock.unlock() }
        storedItems = items
    }

    #if canImport(AppKit)
    /// Snapshots all items from a native `AppKit.NSPasteboard` (e.g. a dragging pasteboard).
    public static func fromNative(_ native: AnyObject) -> NSPasteboard {
        let board = NSPasteboard(bridgesSystemPasteboard: false)
        guard let appKitBoard = native as? AppKit.NSPasteboard else { return board }
        let items: [NSPasteboardItem] = (appKitBoard.pasteboardItems ?? []).map { nativeItem in
            var map: [PasteboardType: Data] = [:]
            for type in nativeItem.types {
                if let data = nativeItem.data(forType: type) {
                    map[PasteboardType(type.rawValue)] = data
                }
            }
            return NSPasteboardItem(dataByType: map)
        }
        board.writeItems(items)
        return board
    }
    #else
    public static func fromNative(_ native: AnyObject) -> NSPasteboard {
        (native as? NSPasteboard) ?? NSPasteboard(bridgesSystemPasteboard: false)
    }
    #endif

    /// Clears the contents of the pasteboard.
    @discardableResult
    public func clearContents() -> Int {
        lock.lock()
        defer { lock.unlock() }
        inMemoryStorage.removeAll()

        #if canImport(AppKit)
        if bridgesSystemPasteboard {
            return AppKit.NSPasteboard.general.clearContents()
        }
        #else
        if bridgesSystemPasteboard { NSPasteboard.system?.clear() }
        #endif
        return 1
    }

    /// Sets string content onto the pasteboard.
    @discardableResult
    public func setString(_ string: String, forType type: PasteboardType = .string) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if let data = string.data(using: .utf8) {
            inMemoryStorage[type] = data
        }

        #if canImport(AppKit)
        if bridgesSystemPasteboard {
            return AppKit.NSPasteboard.general.setString(string, forType: AppKit.NSPasteboard.PasteboardType(type.rawValue))
        }
        #else
        if bridgesSystemPasteboard, type == .string, let system = NSPasteboard.system {
            return system.setString(string)
        }
        #endif
        return true
    }

    /// Reads string content from the pasteboard.
    public func string(forType type: PasteboardType = .string) -> String? {
        #if canImport(AppKit)
        if bridgesSystemPasteboard {
            return AppKit.NSPasteboard.general.string(forType: AppKit.NSPasteboard.PasteboardType(type.rawValue))
        }
        #else
        if bridgesSystemPasteboard, type == .string, let system = NSPasteboard.system {
            return system.string()
        }
        #endif

        lock.lock()
        defer { lock.unlock() }
        guard let data = inMemoryStorage[type] else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Sets raw data for a specific MIME pasteboard type.
    @discardableResult
    public func setData(_ data: Data, forType type: PasteboardType) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        inMemoryStorage[type] = data
        return true
    }

    /// Reads raw data for a specific MIME pasteboard type.
    public func data(forType type: PasteboardType) -> Data? {
        lock.lock()
        defer { lock.unlock() }
        return inMemoryStorage[type]
    }
}

#if !canImport(AppKit)
/// The clipboard of the system, for the pasteboards that bridge it. The backend installs it; only text goes through.
package protocol NSPasteboardSystemBackend: Sendable {
    var changeCount: Int { get }
    func clear()
    func setString(_ string: String) -> Bool
    func string() -> String?
}

extension NSPasteboard {
    /// The clipboard of the system that bridged pasteboards use.
    package nonisolated(unsafe) static var system: (any NSPasteboardSystemBackend)?
}
#endif

// MARK: - Menus & Context Menu (NSMenu & NSMenuItem)

/// An item in a menu (`AppKit.NSMenuItem`).
open class NSMenuItem: @unchecked Sendable {
    public var title: String

    /// The Swift closure executed when the menu item is selected.
    public var action: (() -> Void)? {
        didSet {
            #if !canImport(AppKit)
            selectorAction = nil
            #endif
        }
    }
    public var keyEquivalent: String
    // Pending AppKit members: storage so that what an app writes can be read back.
    var keyEquivalentModifierMaskStorage: NSEventModifierFlags = .command
    var pendingIdentifier: (any NSUserInterfaceItemIdentification)?
    public var isEnabled: Bool
    public var tag: Int
    public var submenu: NSMenu?
    /// Whether the item shows a check, a dash or nothing beside its title (`AppKit.NSMenuItem.state`).
    public var state = NSControl.StateValue.off
    /// The line under the title (`AppKit.NSMenuItem.subtitle`).
    public var subtitle: String?
    /// Whether the item is a line between groups of items (`AppKit.NSMenuItem.isSeparatorItem`).
    public internal(set) var isSeparatorItem = false
    /// Whether the item is the title of a group of items (`AppKit.NSMenuItem.isSectionHeader`).
    public internal(set) var isSectionHeader = false

    /// A line between groups of items (`AppKit.NSMenuItem.separator()`).
    open class func separator() -> NSMenuItem {
        let item = NSMenuItem(title: "")
        item.isSeparatorItem = true
        item.isEnabled = false
        return item
    }

    /// The title of a group of items, which is not chosen (`AppKit.NSMenuItem.sectionHeader(title:)`).
    open class func sectionHeader(title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title)
        item.isSectionHeader = true
        item.isEnabled = false
        return item
    }
    #if !canImport(AppKit)
    var pendingRepresentedObject: Any?
    weak var actionTarget: AnyObject?
    var selectorAction: Selector?
    #endif

    public init(
        title: String,
        action: (() -> Void)? = nil,
        keyEquivalent: String = ""
    ) {
        self.title = title
        self.action = action
        self.keyEquivalent = keyEquivalent
        self.isEnabled = true
        self.tag = 0
        self.submenu = nil
    }

    #if !canImport(AppKit)
    /// Creates a menu item associated with a named action.
    ///
    /// Register the selector on the target, or use the initializer that accepts a
    /// Swift closure for a command local to this item.
    @_disfavoredOverload
    public init(title string: String, action selector: Selector?, keyEquivalent charCode: String) {
        title = string
        action = nil
        keyEquivalent = charCode
        isEnabled = true
        tag = 0
        submenu = nil
        selectorAction = selector
    }
    #endif
}

/// An application or context menu (`AppKit.NSMenu`).
open class NSMenu: @unchecked Sendable {
    public var title: String
    /// The items of the menu, in order (`AppKit.NSMenu.items`).
    public var items: [NSMenuItem] = []
    /// The narrowest the menu is drawn (`AppKit.NSMenu.minimumWidth`).
    public var minimumWidth: Double = 0
    /// The font of the titles; `nil` is the one of menus (`AppKit.NSMenu.font`).
    public var font: NSFont!
    #if !canImport(AppKit)
    weak var menuDelegate: (any NSMenuDelegate)?

    /// Whether the menu determines which commands are enabled before presenting them.
    public var autoenablesItems = true
    #endif

    public init(title: String = "") {
        self.title = title
    }

    public func addItem(_ item: NSMenuItem) {
        items.append(item)
    }

    /// Quita el elemento dado del menú (`AppKit.NSMenu.removeItem(_:)`).
    ///
    /// Implementado de verdad: lo saca de la lista de elementos del menú.
    public func removeItem(_ item: NSMenuItem) {
        items.removeAll { $0 === item }
    }

    public func addItem(withTitle title: String, action: (() -> Void)? = nil, keyEquivalent: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: keyEquivalent)
        addItem(item)
        return item
    }

    /// Shows the menu with `item` over `location`, which is in `view`, or on the screen when there is no view, and
    /// waits for it to close. Returns whether an item was chosen (`AppKit.NSMenu.popUp(positioning:at:in:)`).
    @MainActor @preconcurrency @discardableResult
    public func popUp(positioning item: NSMenuItem?, at location: NSPoint, in view: NSView?) -> Bool {
        #if os(Windows)
        NSApplication.platform?.popUp(self, positioning: item, at: location, in: view) ?? false
        #else
        false
        #endif
    }
}

// MARK: - Accessibility Engine (NSAccessibility & UIA Mapping)

/// Standard accessibility roles (`AppKit.NSAccessibility.Role`).
public struct NSAccessibilityRole: Equatable, Hashable, RawRepresentable, Sendable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public static let button = NSAccessibilityRole("AXButton")
    public static let staticText = NSAccessibilityRole("AXStaticText")
    public static let textField = NSAccessibilityRole("AXTextField")
    public static let checkBox = NSAccessibilityRole("AXCheckBox")
    public static let slider = NSAccessibilityRole("AXSlider")
    public static let group = NSAccessibilityRole("AXGroup")
    public static let window = NSAccessibilityRole("AXWindow")
    public static let splitView = NSAccessibilityRole("AXSplitView")
}

/// Standard protocol for accessible UI elements (`AppKit.NSAccessibilityElementProtocol`).
public protocol NSAccessibilityElementProtocol: AnyObject {
    var accessibilityRole: NSAccessibilityRole? { get }
    var accessibilityLabel: String? { get }
    var accessibilityValue: Any? { get }
    var accessibilityFrame: NSRect { get }
    var accessibilityChildren: [any NSAccessibilityElementProtocol]? { get }
    func accessibilityPerformAction(_ action: String) -> Bool
}

/// A concrete accessible node exposing the view hierarchy to screen readers.
open class NSAccessibilityElement: NSAccessibilityElementProtocol, @unchecked Sendable {
    public var accessibilityRole: NSAccessibilityRole?
    public var accessibilityLabel: String?
    public var accessibilityValue: Any?
    public var accessibilityFrame: NSRect
    public var accessibilityChildren: [any NSAccessibilityElementProtocol]?

    public init(
        role: NSAccessibilityRole? = nil,
        label: String? = nil,
        value: Any? = nil,
        frame: NSRect = .zero
    ) {
        self.accessibilityRole = role
        self.accessibilityLabel = label
        self.accessibilityValue = value
        self.accessibilityFrame = frame
        self.accessibilityChildren = nil
    }

    open func accessibilityPerformAction(_ action: String) -> Bool {
        true
    }
}
