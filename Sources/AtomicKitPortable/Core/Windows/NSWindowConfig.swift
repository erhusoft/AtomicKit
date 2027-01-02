import Foundation
import AtomicGraphics
#if canImport(AppKit)
import AppKit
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
    public static let utilityWindow = NSWindowStyleMask(rawValue: 1 << 4)
    public static let docModalWindow = NSWindowStyleMask(rawValue: 1 << 6)
    public static let nonactivatingPanel = NSWindowStyleMask(rawValue: 1 << 7)
    public static let hudWindow = NSWindowStyleMask(rawValue: 1 << 13)
    public static let fullSizeContentView = NSWindowStyleMask(rawValue: 1 << 15)
}

/// Constants that specify the style of a window's toolbar (`AppKit.NSWindow.ToolbarStyle`).
public enum NSWindowToolbarStyle: Int, Sendable, Equatable {
    case automatic = 0
    case expanded = 1
    case preference = 2
    case unified = 3
    case unifiedCompact = 4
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
    public let cgColor: AtomicGraphics.CGColor
    public let redComponent: Double
    public let greenComponent: Double
    public let blueComponent: Double
    public let alphaComponent: Double
    /// What a color of the system is in the dark look, when it changes with the look; the components above are those
    /// of the light look. Nil for the colors an app makes.
    let darkVariant: DarkVariant?

    /// The red, green, blue and alpha of a color of the system in the dark look.
    struct DarkVariant: Hashable, Sendable {
        let red: Double, green: Double, blue: Double, alpha: Double
    }

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1.0) {
        self.redComponent = red
        self.greenComponent = green
        self.blueComponent = blue
        self.alphaComponent = alpha
        self.cgColor = AtomicGraphics.CGColor(red: red, green: green, blue: blue, alpha: alpha)
        self.darkVariant = nil
    }

    /// A color of the system that is one thing in the light look and another in the dark, as AppKit's catalog colors
    /// are.
    init(light: (Double, Double, Double, Double), dark: (Double, Double, Double, Double)) {
        self.redComponent = light.0
        self.greenComponent = light.1
        self.blueComponent = light.2
        self.alphaComponent = light.3
        self.cgColor = AtomicGraphics.CGColor(red: light.0, green: light.1, blue: light.2, alpha: light.3)
        self.darkVariant = DarkVariant(red: dark.0, green: dark.1, blue: dark.2, alpha: dark.3)
    }

    /// The color as it is drawn in the light or the dark look: a color of the system takes the components of that
    /// look, any other stays as it is.
    package func resolved(dark: Bool) -> NSColor {
        guard dark, let darkVariant else { return self }
        return NSColor(red: darkVariant.red, green: darkVariant.green, blue: darkVariant.blue, alpha: darkVariant.alpha)
    }

    /// A gray of the given whiteness (`AppKit.NSColor.init(white:alpha:)`).
    public init(white: Double, alpha: Double) {
        self.init(red: white, green: white, blue: white, alpha: alpha)
    }

    public init(srgbRed red: Double, green: Double, blue: Double, alpha: Double = 1.0) {
        self.init(red: red, green: green, blue: blue, alpha: alpha)
    }

    public static let black = NSColor(red: 0, green: 0, blue: 0)
    public static let white = NSColor(red: 1, green: 1, blue: 1)
    public static let clear = NSColor(red: 0, green: 0, blue: 0, alpha: 0)
    public static let windowBackgroundColor = NSColor(red: 0.95, green: 0.95, blue: 0.95)
    public static let controlAccentColor = NSColor(red: 0.0, green: 0.48, blue: 1.0)
    // The colors of text, as macOS 15 resolves them in sRGB in the light and the dark look.
    /// The color of the text of labels (`AppKit.NSColor.labelColor`).
    public static let labelColor = NSColor(light: (0, 0, 0, 0.847), dark: (1, 1, 1, 0.847))
    /// The color of less important text (`AppKit.NSColor.secondaryLabelColor`).
    public static let secondaryLabelColor = NSColor(light: (0, 0, 0, 0.498), dark: (1, 1, 1, 0.549))
    #if !canImport(AppKit)
    public static let controlBackgroundColor = NSColor(red: 1, green: 1, blue: 1, alpha: 0.9999)
    public static let separatorColor = NSColor(red: 0, green: 0, blue: 0, alpha: 0.1)
    #endif

    /// The live system accent color in sRGB (queries AppKit on macOS, falls back to `controlAccentColor`).
    public static var systemControlAccentColor: NSColor {
        #if canImport(AppKit)
        if let srgb = AppKit.NSColor.controlAccentColor.usingColorSpace(.sRGB) {
            return NSColor(
                red: Double(srgb.redComponent),
                green: Double(srgb.greenComponent),
                blue: Double(srgb.blueComponent),
                alpha: Double(srgb.alphaComponent)
            )
        }
        #endif
        return .controlAccentColor
    }
}

