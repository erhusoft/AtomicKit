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
    /// How many times a second the screen is drawn (`AppKit.NSScreen.maximumFramesPerSecond`).
    public let maximumFramesPerSecond: Int

    public init(frame: NSRect = NSRect(x: 0, y: 0, width: 1920, height: 1080), visibleFrame: NSRect? = nil,
                scaleFactor: Double = 1.0, maximumFramesPerSecond: Int = 60) {
        self.frame = frame
        self.visibleFrame = visibleFrame ?? frame
        self.scaleFactor = scaleFactor
        self.maximumFramesPerSecond = maximumFramesPerSecond
    }

    /// The scale factor of the screen (`AppKit.NSScreen.backingScaleFactor`).
    public var backingScaleFactor: Double { scaleFactor }

    /// The screen of the system that has the menu bar or the taskbar, as the backend of the system says, or one of
    /// 1920 x 1080 where there is none.
    package nonisolated(unsafe) static var mainScreenProvider: (() -> NSScreen?)?

    public static var main: NSScreen? {
        mainScreenProvider?() ?? NSScreen()
    }
}

// MARK: - Pasteboard & MIME Types (NSPasteboard)

/// An object that transfers data to and from the pasteboard server (`AppKit.NSPasteboard`).
///
/// Its items work as AppKit's: `clearContents()` empties it and changes `changeCount`, setting data puts it on the first
/// item, `writeObjects(_:)` adds items, and the text of several items is read joined by new lines. On Windows the
/// general one is the clipboard of the system.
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
        public static let rtf = PasteboardType("public.rtf")
        public static let png = PasteboardType("public.png")
        public static let tiff = PasteboardType("public.tiff")
        public static let URL = PasteboardType("public.url")
        public static let fileURL = PasteboardType("public.file-url")
        public static let pdf = PasteboardType("com.adobe.pdf")
        public static let rtfd = PasteboardType("com.apple.rtfd")
        public static let tabularText = PasteboardType("public.utf8-tab-separated-values-text")
    }

    /// The shared general pasteboard.
    public static let general = NSPasteboard(bridgesSystemPasteboard: true)

    /// A pasteboard of its own, which no other one shares (`AppKit.NSPasteboard.withUniqueName()`).
    public static func withUniqueName() -> NSPasteboard { NSPasteboard() }

    private var items: [NSPasteboardItem] = []
    private var count = 0
    #if !canImport(AppKit)
    /// The count of the clipboard of the system when its items were last read or written here.
    private var systemCount: Int?
    #endif
    private let lock = NSLock()
    public var bridgesSystemPasteboard: Bool

    public init(bridgesSystemPasteboard: Bool = false) {
        self.bridgesSystemPasteboard = bridgesSystemPasteboard
    }

    #if !canImport(AppKit)
    /// The clipboard of the system, when this one is it.
    private var system: (any NSPasteboardSystemBackend)? { bridgesSystemPasteboard ? NSPasteboard.system : nil }

    /// What is on it now: on the clipboard of the system, what it has, read again only when it changed.
    private func currentItems() -> [NSPasteboardItem] {
        guard let system else { return items }
        let now = system.changeCount
        if systemCount != now {
            items = system.items().map { NSPasteboardItem(orderedData: $0) }
            systemCount = system.changeCount
        }
        return items
    }

    /// Puts what it has on the clipboard of the system.
    @discardableResult
    private func publish() -> Bool {
        guard let system else { return true }
        let done = system.write(items.map(\.orderedData))
        systemCount = system.changeCount
        return done
    }
    #endif

    private func locked<Value>(_ body: () -> Value) -> Value {
        lock.lock()
        defer { lock.unlock() }
        return body()
    }

    /// Monotonically increasing count that changes whenever the pasteboard contents change.
    public var changeCount: Int {
        #if canImport(AppKit)
        if bridgesSystemPasteboard { return AppKit.NSPasteboard.general.changeCount }
        #else
        if let system { return system.changeCount }
        #endif
        return locked { count }
    }

    /// The items it has (`AppKit.NSPasteboard.pasteboardItems`).
    public var pasteboardItems: [NSPasteboardItem]? {
        locked {
            #if canImport(AppKit)
            return items
            #else
            return currentItems()
            #endif
        }
    }

    /// The types of its items, in the order they were given (`AppKit.NSPasteboard.types`).
    public var types: [PasteboardType]? {
        #if canImport(AppKit)
        if bridgesSystemPasteboard {
            return AppKit.NSPasteboard.general.types?.map { PasteboardType($0.rawValue) }
        }
        #endif
        var found: [PasteboardType] = []
        for item in pasteboardItems ?? [] { for type in item.types where !found.contains(type) { found.append(type) } }
        return found
    }

    /// Replaces the stored pasteboard items (for headless or bridged drag pasteboards).
    public func writeItems(_ items: [NSPasteboardItem]) {
        locked {
            self.items = items
            #if !canImport(AppKit)
            publish()
            #endif
        }
    }

    #if canImport(AppKit)
    /// Snapshots all items from a native `AppKit.NSPasteboard` (e.g. a dragging pasteboard).
    public static func fromNative(_ native: AnyObject) -> NSPasteboard {
        let board = NSPasteboard(bridgesSystemPasteboard: false)
        guard let appKitBoard = native as? AppKit.NSPasteboard else { return board }
        let items: [NSPasteboardItem] = (appKitBoard.pasteboardItems ?? []).map { nativeItem in
            let item = NSPasteboardItem()
            for type in nativeItem.types {
                if let data = nativeItem.data(forType: type) {
                    item.setData(data, forType: PasteboardType(type.rawValue))
                }
            }
            return item
        }
        board.writeItems(items)
        return board
    }
    #else
    public static func fromNative(_ native: AnyObject) -> NSPasteboard {
        (native as? NSPasteboard) ?? NSPasteboard(bridgesSystemPasteboard: false)
    }
    #endif

    /// Clears the contents of the pasteboard, and gives its new count (`AppKit.NSPasteboard.clearContents()`).
    @discardableResult
    public func clearContents() -> Int {
        #if canImport(AppKit)
        if bridgesSystemPasteboard {
            return AppKit.NSPasteboard.general.clearContents()
        }
        #endif
        return locked {
            items = []
            #if !canImport(AppKit)
            if let system {
                system.clear()
                systemCount = system.changeCount
                return system.changeCount
            }
            #endif
            count += 1
            return count
        }
    }

    /// Clears it and says what types will be on it (`AppKit.NSPasteboard.declareTypes(_:owner:)`).
    @discardableResult
    public func declareTypes(_ newTypes: [PasteboardType], owner newOwner: Any?) -> Int {
        clearContents()
    }

    /// Says that more types will be on it (`AppKit.NSPasteboard.addTypes(_:owner:)`). Their data is set with
    /// `setData(_:forType:)`.
    @discardableResult
    public func addTypes(_ newTypes: [PasteboardType], owner newOwner: Any?) -> Int {
        changeCount
    }

    /// Adds the items of `objects` (`AppKit.NSPasteboard.writeObjects(_:)`).
    @discardableResult
    public func writeObjects(_ objects: [any NSPasteboardWriting]) -> Bool {
        #if canImport(AppKit)
        // On the Mac the writers are AppKit's.
        if bridgesSystemPasteboard { return AppKit.NSPasteboard.general.writeObjects(objects) }
        let added = objects.compactMap { $0 as? NSPasteboardItem }
        #else
        let added = objects.map { object -> NSPasteboardItem in
            if let item = object as? NSPasteboardItem { return item }
            let item = NSPasteboardItem()
            for type in object.writableTypes(for: self) {
                if let data = NSPasteboardItem.data(of: object.pasteboardPropertyList(forType: type)) {
                    item.setData(data, forType: type)
                }
            }
            return item
        }
        #endif
        return locked {
            #if !canImport(AppKit)
            _ = currentItems()
            #endif
            items += added
            #if !canImport(AppKit)
            return publish()
            #else
            return true
            #endif
        }
    }

    /// Sets string content onto the pasteboard.
    @discardableResult
    public func setString(_ string: String, forType type: PasteboardType = .string) -> Bool {
        #if canImport(AppKit)
        if bridgesSystemPasteboard {
            return AppKit.NSPasteboard.general.setString(string, forType: AppKit.NSPasteboard.PasteboardType(type.rawValue))
        }
        #endif
        return setData(Data(string.utf8), forType: type)
    }

    /// Reads string content from the pasteboard.
    public func string(forType type: PasteboardType = .string) -> String? {
        #if canImport(AppKit)
        if bridgesSystemPasteboard {
            return AppKit.NSPasteboard.general.string(forType: AppKit.NSPasteboard.PasteboardType(type.rawValue))
        }
        #endif
        return data(forType: type).flatMap { String(data: $0, encoding: .utf8) }
    }

    /// Puts `data` on the first item, as `type` (`AppKit.NSPasteboard.setData(_:forType:)`).
    @discardableResult
    public func setData(_ data: Data, forType type: PasteboardType) -> Bool {
        #if canImport(AppKit)
        if bridgesSystemPasteboard {
            return AppKit.NSPasteboard.general.setData(data, forType: AppKit.NSPasteboard.PasteboardType(type.rawValue))
        }
        #endif
        return locked {
            #if !canImport(AppKit)
            _ = currentItems()
            #endif
            if items.isEmpty { items = [NSPasteboardItem()] }
            items[0].setData(data, forType: type)
            #if !canImport(AppKit)
            return publish()
            #else
            return true
            #endif
        }
    }

    /// What the first item that has `type` has; for text, that of all the items, a line each
    /// (`AppKit.NSPasteboard.data(forType:)`).
    public func data(forType type: PasteboardType) -> Data? {
        #if canImport(AppKit)
        if bridgesSystemPasteboard {
            return AppKit.NSPasteboard.general.data(forType: AppKit.NSPasteboard.PasteboardType(type.rawValue))
        }
        #endif
        let found = (pasteboardItems ?? []).compactMap { $0.data(forType: type) }
        guard found.count > 1, type == .string else { return found.first }
        return Data(found.map { String(decoding: $0, as: UTF8.self) }.joined(separator: "\n").utf8)
    }
}

#if canImport(AppKit)
/// On the Mac an item of AtomicKit is a writer of AppKit's, so it goes on AppKit's pasteboards.
extension NSPasteboardItem: AppKit.NSPasteboardWriting {
    public func writableTypes(for pasteboard: AppKit.NSPasteboard) -> [AppKit.NSPasteboard.PasteboardType] {
        types.map { AppKit.NSPasteboard.PasteboardType($0.rawValue) }
    }

    public func pasteboardPropertyList(forType type: AppKit.NSPasteboard.PasteboardType) -> Any? {
        data(forType: NSPasteboard.PasteboardType(type.rawValue))
    }
}
#endif

#if !canImport(AppKit)
/// The clipboard of the system, for the pasteboards that bridge it. The backend installs it.
package protocol NSPasteboardSystemBackend: Sendable {
    var changeCount: Int { get }
    func clear()
    /// The items there: each with its types, in order, and what it has of each.
    func items() -> [[(type: NSPasteboard.PasteboardType, data: Data)]]
    /// Puts `items` there in place of what there is.
    func write(_ items: [[(type: NSPasteboard.PasteboardType, data: Data)]]) -> Bool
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

    /// The view the menu is being shown for, while it is brought up to date; the items are checked against its
    /// responder chain.
    weak var contextViewForUpdate: NSView?

    /// Whether the delegate was already asked to fill the menu for the showing that is starting, as a context menu
    /// asks it before it tells the menu will open.
    var delegateWasAskedToUpdate = false

    /// Enables or disables the items by their actions and the responder chain (`AppKit.NSMenu.update()`). As in
    /// AppKit it does not ask the delegate; a subclass may override it to rebuild its items.
    @MainActor
    open func update() {
        update(contextView: contextViewForUpdate)
    }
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

