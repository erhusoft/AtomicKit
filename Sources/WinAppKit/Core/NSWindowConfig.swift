import Foundation
import WinCoreGraphics
#if canImport(WinSDK)
import WinSDK
#endif

public struct NSDirectionalEdgeInsets: Sendable, Equatable {
    public var top: Double
    public var leading: Double
    public var bottom: Double
    public var trailing: Double

    public init(top: Double = 0, leading: Double = 0, bottom: Double = 0, trailing: Double = 0) {
        self.top = top
        self.leading = leading
        self.bottom = bottom
        self.trailing = trailing
    }

    public static let zero = NSDirectionalEdgeInsets()
}

// MARK: - Window Styles & Configuration

/// Options that determine a window's style and appearance (`AppKit.NSWindow.StyleMask`).
public struct NSWindowStyleMask: OptionSet, Sendable {
    public let rawValue: UInt

    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    public static let borderless = NSWindowStyleMask([])
    public static let titled = NSWindowStyleMask(rawValue: 1 << 0)
    public static let closable = NSWindowStyleMask(rawValue: 1 << 1)
    public static let miniaturizable = NSWindowStyleMask(rawValue: 1 << 2)
    public static let resizable = NSWindowStyleMask(rawValue: 1 << 3)
    public static let fullSizeContentView = NSWindowStyleMask(rawValue: 1 << 15)
}

/// Hit-test results for custom window chrome arbitration (`WM_NCHITTEST`).
public enum NSWindowHitTestResult: Int32, Sendable {
    case client = 1          // HTCLIENT
    case caption = 2         // HTCAPTION (Draggable area / title bar)
    case closeButton = 20    // HTCLOSE
    case minButton = 8       // HTMINBUTTON
    case maxButton = 9       // HTMAXBUTTON
    case left = 10           // HTLEFT
    case right = 11          // HTRIGHT
    case top = 12            // HTTOP
    case topLeft = 13        // HTTOPLEFT
    case topRight = 14       // HTTOPRIGHT
    case bottom = 15         // HTBOTTOM
    case bottomLeft = 16     // HTBOTTOMLEFT
    case bottomRight = 17    // HTBOTTOMRIGHT
}

/// Constants that specify how a window buffers its drawing (`AppKit.NSWindow.BackingStoreType`).
public enum NSBackingStoreType: UInt, Sendable {
    case retained = 0
    case nonretained = 1
    case buffered = 2
}

// MARK: - Color

/// A color representation in the display system (`AppKit.NSColor`).
public struct NSColor: Equatable, Hashable, Sendable {
    public let cgColor: CGColor

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1.0) {
        self.cgColor = CGColor(red: red, green: green, blue: blue, alpha: alpha)
    }

    public static let black = NSColor(red: 0, green: 0, blue: 0)
    public static let white = NSColor(red: 1, green: 1, blue: 1)
    public static let clear = NSColor(red: 0, green: 0, blue: 0, alpha: 0)
    public static let windowBackgroundColor = NSColor(red: 0.95, green: 0.95, blue: 0.95)
    public static let controlAccentColor = NSColor(red: 0.0, green: 0.48, blue: 1.0)
    public static let labelColor = NSColor(red: 0.1, green: 0.1, blue: 0.1)
    public static let secondaryLabelColor = NSColor(red: 0.45, green: 0.45, blue: 0.45)
}

