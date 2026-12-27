import Foundation
#if canImport(AppKit)
import AppKit
#endif

// MARK: - NSToolbarItem

/// A single item in a window's toolbar (`AppKit.NSToolbarItem`).
@MainActor @preconcurrency
open class NSToolbarItem {
    public struct Identifier: RawRepresentable, Equatable, Hashable, Sendable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }

        public static let flexibleSpace = Identifier("NSToolbarFlexibleSpaceItem")
        public static let space = Identifier("NSToolbarSpaceItem")
    }

    #if !canImport(AppKit)
    private var pendingIsBordered: Bool = false

    /// Whether the item should be shown with a border.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var isBordered: Bool {
        get {
            AtomicKitPending.note("NSToolbarItem.isBordered")
            return pendingIsBordered
        }
        set {
            AtomicKitPending.note("NSToolbarItem.isBordered")
            pendingIsBordered = newValue
        }
    }

    private weak var pendingTarget: AnyObject?

    /// The recipient of the toolbar action.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value. Invoking the action requires a Swift action dispatch mechanism.
    open var target: AnyObject? {
        get {
            AtomicKitPending.note("NSToolbarItem.target")
            return pendingTarget
        }
        set {
            AtomicKitPending.note("NSToolbarItem.target")
            pendingTarget = newValue
        }
    }

    private var pendingAction: Selector?

    /// The selector sent by the toolbar item.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value. Invoking the action requires a Swift action dispatch mechanism.
    open var action: Selector? {
        get {
            AtomicKitPending.note("NSToolbarItem.action")
            return pendingAction
        }
        set {
            AtomicKitPending.note("NSToolbarItem.action")
            pendingAction = newValue
        }
    }
    #endif

    public let itemIdentifier: Identifier
    public var label: String = ""
    /// The name in the panel where the toolbar is customized; that of the item when it has none.
    public var paletteLabel: String = ""
    /// Whether it goes before the title of the window.
    public var isNavigational = false
    /// The view hosted by this toolbar item (either an `AtomicKit.NSView` or a bridged native view).
    public var view: AnyObject?

    public init(itemIdentifier: Identifier) {
        self.itemIdentifier = itemIdentifier
    }
}

/// A separator that stays over a divider of a split view (`AppKit.NSTrackingSeparatorToolbarItem`).
@MainActor @preconcurrency
open class NSTrackingSeparatorToolbarItem: NSToolbarItem {
    /// The native split view it follows.
    public weak var splitView: AnyObject?
    public var dividerIndex: Int

    public init(identifier: Identifier, splitView: AnyObject, dividerIndex: Int) {
        self.splitView = splitView
        self.dividerIndex = dividerIndex
        super.init(itemIdentifier: identifier)
    }
}

// MARK: - NSToolbarDelegate

/// The interface a toolbar uses to ask its delegate for items and identifiers (`AppKit.NSToolbarDelegate`).
@MainActor @preconcurrency
public protocol NSToolbarDelegate: AnyObject {
    func toolbar(
        _ toolbar: NSToolbar,
        itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
        willBeInsertedIntoToolbar flag: Bool
    ) -> NSToolbarItem?

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier]
    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier]
}

public extension NSToolbarDelegate {
    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [] }
    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [] }
}

// MARK: - NSToolbar

/// An object that manages the space above a window's content (`AppKit.NSToolbar`).
///
/// On macOS, `NSToolbar` wraps a native `AppKit.NSToolbar` (unless initialized with `headless: true`)
/// so that native AppKit windows display real macOS toolbars while keeping callers free of `AppKit`.
/// In headless or non-macOS environments, it maintains its items in memory via `delegate`.
@MainActor @preconcurrency
open class NSToolbar {
    public enum DisplayMode: Int, Sendable, Equatable {
        case `default` = 0
        case iconAndLabel = 1
        case iconOnly = 2
        case labelOnly = 3
    }

    public let identifier: String
    public let isHeadless: Bool
    public weak var delegate: (any NSToolbarDelegate)?

    public var displayMode: DisplayMode = .default {
        didSet { syncNativeSettings() }
    }

    public var allowsUserCustomization: Bool = false {
        didSet { syncNativeSettings() }
    }

    /// Whether what the user changes is kept for the next time.
    public var autosavesConfiguration: Bool = false {
        didSet { syncNativeSettings() }
    }

    /// The items kept in the middle of the window while there is room.
    public var centeredItemIdentifiers: Set<NSToolbarItem.Identifier> = [] {
        didSet { if centeredItemIdentifiers != oldValue { syncNativeSettings() } }
    }

    /// The items there are, which the user may have changed.
    public var items: [NSToolbarItem] {
        #if canImport(AppKit)
        if let native = _nativeToolbar { return native.items.map(Self.item(for:)) }
        #endif
        return ownItems
    }

    private var ownItems: [NSToolbarItem] = []

    #if canImport(AppKit)
    private var _nativeToolbar: AppKit.NSToolbar?
    private var _nativeDelegate: _NativeToolbarDelegateAdapter?
    #endif

    public init(identifier: String, headless: Bool = false) {
        self.identifier = identifier
        self.isHeadless = headless
    }

    /// Inserts an item with `itemIdentifier` at `index`.
    open func insertItem(withItemIdentifier itemIdentifier: NSToolbarItem.Identifier, at index: Int) {
        let clampedIndex = max(0, min(index, items.count))
        #if canImport(AppKit)
        if !isHeadless, let native = _nativeToolbar {
            let nativeID = Self.nativeIdentifier(for: itemIdentifier)
            let nativeIndex = max(0, min(index, native.items.count))
            native.insertItem(withItemIdentifier: nativeID, at: nativeIndex)
            return
        }
        #endif
        if let item = resolveItem(for: itemIdentifier, willBeInserted: true) {
            ownItems.insert(item, at: clampedIndex)
        }
    }

    /// Removes the item at `index`.
    open func removeItem(at index: Int) {
        #if canImport(AppKit)
        if !isHeadless, let native = _nativeToolbar {
            if native.items.indices.contains(index) {
                native.removeItem(at: index)
            }
            return
        }
        #endif
        guard items.indices.contains(index) else { return }
        ownItems.remove(at: index)
    }

    /// Attaches this toolbar to an `AtomicKit.NSWindow` (headless or cross-platform).
    public func attach(to window: NSWindow) {
        window.toolbar = self
        if items.isEmpty, let delegate {
            let defaults = delegate.toolbarDefaultItemIdentifiers(self)
            for (idx, id) in defaults.enumerated() {
                insertItem(withItemIdentifier: id, at: idx)
            }
        }
    }

    /// Detaches this toolbar from an `AtomicKit.NSWindow` if it is currently attached.
    public func detach(from window: NSWindow) {
        if window.toolbar === self {
            window.toolbar = nil
        }
    }

    /// Returns whether this toolbar is currently attached to `window`.
    public func isAttached(to window: NSWindow) -> Bool {
        window.toolbar === self
    }

    /// Resolves an item for `itemIdentifier`, handling built-in space identifiers and delegating custom ones.
    fileprivate func resolveItem(for itemIdentifier: NSToolbarItem.Identifier, willBeInserted: Bool) -> NSToolbarItem? {
        if itemIdentifier == .flexibleSpace || itemIdentifier == .space {
            return NSToolbarItem(itemIdentifier: itemIdentifier)
        }
        return delegate?.toolbar(self, itemForItemIdentifier: itemIdentifier, willBeInsertedIntoToolbar: willBeInserted)
    }

    private func syncNativeSettings() {
        #if canImport(AppKit)
        guard let native = _nativeToolbar else { return }
        switch displayMode {
        case .default: native.displayMode = .default
        case .iconAndLabel: native.displayMode = .iconAndLabel
        case .iconOnly: native.displayMode = .iconOnly
        case .labelOnly: native.displayMode = .labelOnly
        }
        native.allowsUserCustomization = allowsUserCustomization
        native.autosavesConfiguration = autosavesConfiguration
        native.centeredItemIdentifiers = Set(centeredItemIdentifiers.map(Self.nativeIdentifier(for:)))
        #endif
    }

    #if canImport(AppKit)
    /// Returns a read-only `AtomicKit.NSToolbar` snapshot wrapping a native `AppKit.NSToolbar`.
    public static func fromNative(_ native: AppKit.NSToolbar) -> NSToolbar {
        let toolbar = NSToolbar(identifier: native.identifier, headless: true)
        toolbar.ownItems = native.items.map(item(for:))
        toolbar.allowsUserCustomization = native.allowsUserCustomization
        toolbar.autosavesConfiguration = native.autosavesConfiguration
        toolbar.centeredItemIdentifiers = Set(native.centeredItemIdentifiers.map(kitIdentifier(for:)))
        return toolbar
    }

    /// Returns the underlying native `AppKit.NSToolbar` on macOS (creating it on demand).
    public var nativeToolbar: AppKit.NSToolbar {
        ensureNativeToolbar()
    }

    /// Attaches the bridged native toolbar to a native `AppKit.NSWindow`.
    public func attach(toNativeWindow window: AnyObject) {
        guard !isHeadless, let nsWindow = window as? AppKit.NSWindow else { return }
        let native = ensureNativeToolbar()
        if nsWindow.toolbar !== native {
            nsWindow.toolbar = native
        }
    }

    /// Detaches the bridged native toolbar from a native `AppKit.NSWindow` if attached.
    public func detach(fromNativeWindow window: AnyObject) {
        guard let nsWindow = window as? AppKit.NSWindow else { return }
        if let native = _nativeToolbar, nsWindow.toolbar === native {
            nsWindow.toolbar = nil
        }
    }

    /// Returns whether the bridged native toolbar is attached to a native `AppKit.NSWindow`.
    public func isAttached(toNativeWindow window: AnyObject) -> Bool {
        guard let nsWindow = window as? AppKit.NSWindow, let native = _nativeToolbar else { return false }
        return nsWindow.toolbar === native
    }

    private func ensureNativeToolbar() -> AppKit.NSToolbar {
        if let existing = _nativeToolbar {
            return existing
        }
        let native = AppKit.NSToolbar(identifier: identifier)
        let adapter = _NativeToolbarDelegateAdapter(owner: self)
        native.delegate = adapter
        self._nativeDelegate = adapter
        self._nativeToolbar = native
        syncNativeSettings()
        return native
    }

    private static func item(for native: AppKit.NSToolbarItem) -> NSToolbarItem {
        let item = NSToolbarItem(itemIdentifier: kitIdentifier(for: native.itemIdentifier))
        item.label = native.label
        item.paletteLabel = native.paletteLabel
        item.isNavigational = native.isNavigational
        item.view = native.view
        return item
    }

    fileprivate static func nativeIdentifier(for id: NSToolbarItem.Identifier) -> AppKit.NSToolbarItem.Identifier {
        if id == .flexibleSpace { return .flexibleSpace }
        if id == .space { return .space }
        return AppKit.NSToolbarItem.Identifier(id.rawValue)
    }

    fileprivate static func kitIdentifier(for id: AppKit.NSToolbarItem.Identifier) -> NSToolbarItem.Identifier {
        if id == .flexibleSpace { return .flexibleSpace }
        if id == .space { return .space }
        return NSToolbarItem.Identifier(id.rawValue)
    }
    #else
    public func attach(toNativeWindow window: AnyObject) {
        if let kitWindow = window as? NSWindow {
            attach(to: kitWindow)
        }
    }

    public func detach(fromNativeWindow window: AnyObject) {
        if let kitWindow = window as? NSWindow {
            detach(from: kitWindow)
        }
    }

    public func isAttached(toNativeWindow window: AnyObject) -> Bool {
        if let kitWindow = window as? NSWindow {
            return isAttached(to: kitWindow)
        }
        return false
    }
    #endif
}

#if canImport(AppKit)
@MainActor
private final class _NativeToolbarDelegateAdapter: NSObject, AppKit.NSToolbarDelegate {
    weak var owner: NSToolbar?

    init(owner: NSToolbar) {
        self.owner = owner
        super.init()
    }

    func toolbar(
        _ toolbar: AppKit.NSToolbar,
        itemForItemIdentifier itemIdentifier: AppKit.NSToolbarItem.Identifier,
        willBeInsertedIntoToolbar flag: Bool
    ) -> AppKit.NSToolbarItem? {
        guard let owner else { return nil }
        let kitID = NSToolbar.kitIdentifier(for: itemIdentifier)
        guard let kitItem = owner.delegate?.toolbar(
            owner,
            itemForItemIdentifier: kitID,
            willBeInsertedIntoToolbar: flag
        ) else { return nil }
        if let separator = kitItem as? NSTrackingSeparatorToolbarItem {
            guard let split = separator.splitView as? AppKit.NSSplitView else { return nil }
            return AppKit.NSTrackingSeparatorToolbarItem(identifier: itemIdentifier, splitView: split,
                                                         dividerIndex: separator.dividerIndex)
        }
        let nativeItem = AppKit.NSToolbarItem(itemIdentifier: itemIdentifier)
        nativeItem.label = kitItem.label
        nativeItem.paletteLabel = kitItem.paletteLabel.isEmpty ? kitItem.label : kitItem.paletteLabel
        nativeItem.isNavigational = kitItem.isNavigational
        if let view = kitItem.view as? AppKit.NSView {
            nativeItem.view = view
        }
        return nativeItem
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: AppKit.NSToolbar) -> [AppKit.NSToolbarItem.Identifier] {
        guard let owner, let delegate = owner.delegate else { return [] }
        return delegate.toolbarDefaultItemIdentifiers(owner).map(NSToolbar.nativeIdentifier(for:))
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: AppKit.NSToolbar) -> [AppKit.NSToolbarItem.Identifier] {
        guard let owner, let delegate = owner.delegate else { return [] }
        return delegate.toolbarAllowedItemIdentifiers(owner).map(NSToolbar.nativeIdentifier(for:))
    }
}
#endif
