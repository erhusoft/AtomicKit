import Foundation
import AtomicGraphics
#if canImport(AppKit)
import AppKit
#endif

// MARK: - NSCursor

/// A pointer cursor (`AppKit.NSCursor`), keeping `NSCursorStyle` as its underlying shape value.
@MainActor @preconcurrency
open class NSCursor {
    public let style: NSCursorStyle

    /// When `true`, `set()` updates `NSCursor.current` in memory without invoking native AppKit cursors.
    public static var isHeadless: Bool = false

    /// The cursor most recently activated via `set()`.
    public private(set) static var current: NSCursor = .arrow

    public static let arrow = NSCursor(style: .arrow)
    public static let iBeam = NSCursor(style: .iBeam)
    public static let pointingHand = NSCursor(style: .pointingHand)
    public static let resizeLeftRight = NSCursor(style: .resizeLeftRight)
    public static let resizeUpDown = NSCursor(style: .resizeUpDown)
    public static let openHand = NSCursor(style: .openHand)
    public static let closedHand = NSCursor(style: .closedHand)
    public static let crosshair = NSCursor(style: .crosshair)

    public init(style: NSCursorStyle) {
        self.style = style
    }

    #if os(Windows)
    /// The image the cursor draws, when it is one of a picture instead of a shape.
    public private(set) var image: NSImage?
    /// The point of the picture that sits on the pointer, from its top left corner.
    public private(set) var hotSpot = NSPoint(x: 0, y: 0)

    /// A cursor that draws an image of AtomicKit (`AppKit.NSCursor(image:hotSpot:)`).
    public convenience init(image: NSImage, hotSpot: NSPoint) {
        self.init(style: .arrow)
        self.image = image
        self.hotSpot = hotSpot
    }
    #endif

    /// Makes this cursor the current pointer cursor.
    open func set() {
        Self.current = self
        #if canImport(AppKit)
        guard !Self.isHeadless else { return }
        nativeCursor.set()
        #elseif os(Windows)
        if !Self.isHeadless { NSApplication.platform?.show(self) }
        #endif
    }

    #if canImport(AppKit)
    public var nativeCursor: AppKit.NSCursor {
        switch style {
        case .arrow: return .arrow
        case .iBeam: return .iBeam
        case .pointingHand: return .pointingHand
        case .resizeLeftRight: return .resizeLeftRight
        case .resizeUpDown: return .resizeUpDown
        case .openHand: return .openHand
        case .closedHand: return .closedHand
        case .crosshair: return .crosshair
        }
    }
    #endif
}

// MARK: - NSTrackingArea

/// A region of a view that generates mouse-tracking and cursor-update events (`AppKit.NSTrackingArea`).
public final class NSTrackingArea: @unchecked Sendable {
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt

        public init(rawValue: UInt) {
            self.rawValue = rawValue
        }

        public static let mouseEnteredAndExited = Options(rawValue: 0x01)
        public static let mouseMoved = Options(rawValue: 0x02)
        public static let cursorUpdate = Options(rawValue: 0x04)
        public static let activeWhenFirstResponder = Options(rawValue: 0x10)
        public static let activeInKeyWindow = Options(rawValue: 0x20)
        public static let activeInActiveApp = Options(rawValue: 0x40)
        public static let activeAlways = Options(rawValue: 0x80)
        public static let assumeInside = Options(rawValue: 0x100)
        public static let inVisibleRect = Options(rawValue: 0x200)
        public static let enabledDuringMouseDrag = Options(rawValue: 0x400)
    }

    public let rect: NSRect
    public let options: Options
    public weak var owner: AnyObject?
    public let userInfo: [AnyHashable: Any]?

    public init(
        rect: NSRect,
        options: Options = [],
        owner: AnyObject?,
        userInfo: [AnyHashable: Any]? = nil
    ) {
        self.rect = rect
        self.options = options
        self.owner = owner
        self.userInfo = userInfo
    }

    #if canImport(AppKit)
    public func makeNativeTrackingArea() -> AppKit.NSTrackingArea {
        var nativeOptions: AppKit.NSTrackingArea.Options = []
        if options.contains(.mouseEnteredAndExited) { nativeOptions.insert(.mouseEnteredAndExited) }
        if options.contains(.mouseMoved) { nativeOptions.insert(.mouseMoved) }
        if options.contains(.cursorUpdate) { nativeOptions.insert(.cursorUpdate) }
        if options.contains(.activeWhenFirstResponder) { nativeOptions.insert(.activeWhenFirstResponder) }
        if options.contains(.activeInKeyWindow) { nativeOptions.insert(.activeInKeyWindow) }
        if options.contains(.activeInActiveApp) { nativeOptions.insert(.activeInActiveApp) }
        if options.contains(.activeAlways) { nativeOptions.insert(.activeAlways) }
        if options.contains(.assumeInside) { nativeOptions.insert(.assumeInside) }
        if options.contains(.inVisibleRect) { nativeOptions.insert(.inVisibleRect) }
        if options.contains(.enabledDuringMouseDrag) { nativeOptions.insert(.enabledDuringMouseDrag) }
        let nativeRect = AppKit.NSRect(
            x: rect.origin.x,
            y: rect.origin.y,
            width: rect.size.width,
            height: rect.size.height
        )
        return AppKit.NSTrackingArea(rect: nativeRect, options: nativeOptions, owner: owner, userInfo: userInfo)
    }
    #endif
}

// MARK: - NSAppearance

/// An object that manages standard appearance attributes for UI elements (`AppKit.NSAppearance`).
public final class NSAppearance: Equatable, Sendable {
    public struct Name: RawRepresentable, Equatable, Hashable, Sendable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }

        public static let aqua = Name("NSAppearanceNameAqua")
        public static let darkAqua = Name("NSAppearanceNameDarkAqua")
    }

    public let name: Name

    public init?(named name: Name) {
        self.name = name
    }

    public func bestMatch(from appearances: [Name]) -> Name? {
        if appearances.contains(name) { return name }
        return appearances.first
    }

    public static func == (lhs: NSAppearance, rhs: NSAppearance) -> Bool {
        lhs.name == rhs.name
    }

    #if canImport(AppKit)
    public var nativeAppearance: AppKit.NSAppearance? {
        switch name {
        case .darkAqua: return AppKit.NSAppearance(named: .darkAqua)
        case .aqua: return AppKit.NSAppearance(named: .aqua)
        default: return AppKit.NSAppearance(named: AppKit.NSAppearance.Name(name.rawValue))
        }
    }

    public convenience init?(native: AppKit.NSAppearance?) {
        guard let native else { return nil }
        self.init(named: Name(native.name.rawValue))
    }
    #endif
}

// MARK: - NSViewController

/// A controller that manages a view (`AppKit.NSViewController`).
@MainActor @preconcurrency
open class NSViewController: NSResponder {
    private var _view: NSView?
    public var title: String?

    public override init() {
        super.init()
    }

    public init(nibName: String?, bundle: Bundle?) {
        super.init()
    }

    open var view: NSView {
        get {
            if let _view { return _view }
            loadView()
            let loaded = _view ?? NSView(frame: .zero)
            _view = loaded
            viewDidLoad()
            return loaded
        }
        set {
            _view = newValue
        }
    }

    open var isViewLoaded: Bool {
        _view != nil
    }

    open func loadView() {
        _view = NSView(frame: .zero)
    }

    open func viewDidLoad() {}

    #if !canImport(AppKit)
    /// Receives notice that the controller view is about to appear.
    ///
    /// - Note: Pending in AtomicKit: The hosting layer does not dispatch this lifecycle callback yet.
    open func viewWillAppear() {
        AtomicKitPending.note("NSViewController.viewWillAppear()")
    }
    #endif
}

// MARK: - NSViewToolTipOwner

/// A protocol adopted by objects that dynamically supply tooltip strings for a view (`AppKit.NSViewToolTipOwner`).
@MainActor @preconcurrency
public protocol NSViewToolTipOwner: AnyObject {
    func view(
        _ view: NSView,
        stringForToolTip tag: NSView.ToolTipTag,
        point: NSPoint,
        userData data: UnsafeMutableRawPointer?
    ) -> String
}

// MARK: - NSTextInputClient

/// A set of methods that text views implement to interact properly with the text input management system
/// (`AppKit.NSTextInputClient`).
@MainActor @preconcurrency
public protocol NSTextInputClient: AnyObject {
    func insertText(_ string: Any, replacementRange: NSRange)
    func setMarkedText(_ string: Any, selectedRange: NSRange, replacementRange: NSRange)
    func unmarkText()
    func hasMarkedText() -> Bool
    func markedRange() -> NSRange
    func selectedRange() -> NSRange
    func attributedSubstring(forProposedRange range: NSRange, actualRange: NSRangePointer?) -> NSAttributedString?
    func validAttributesForMarkedText() -> [NSAttributedString.Key]
    func firstRect(forCharacterRange range: NSRange, actualRange: NSRangePointer?) -> NSRect
    func characterIndex(for point: NSPoint) -> Int
}
