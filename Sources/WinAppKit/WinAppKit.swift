#if canImport(Darwin)
import Foundation
@_exported import struct Foundation.NSRect
@_exported import struct Foundation.NSPoint
@_exported import struct Foundation.NSSize
@_exported import class AppKit.NSApplication
@_exported import class AppKit.NSWindow
@_exported import class AppKit.NSView
@_exported import class AppKit.NSEvent
@_exported import class AppKit.NSColor
@_exported import protocol AppKit.NSApplicationDelegate
@_exported import AppKit
#else
import WinCoreGraphics
import WinCoreText
#if canImport(WinSDK)
import WinSDK
#endif

public typealias NSRect = CGRect
public typealias NSPoint = CGPoint
public typealias NSSize = CGSize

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

// MARK: - Responder & View

/// Base responder for handling events (`AppKit.NSResponder`).
open class NSResponder {
    public init() {}
}

/// A view element inside a window hierarchy (`AppKit.NSView`).
open class NSView: NSResponder {
    public var frame: NSRect
    public var bounds: NSRect { NSRect(origin: .zero, size: frame.size) }
    public var subviews: [NSView] = []
    public weak var window: NSWindow?

    public init(frame: NSRect) {
        self.frame = frame
        super.init()
    }

    open func draw(_ dirtyRect: NSRect) {}

    open func addSubview(_ view: NSView) {
        subviews.append(view)
        view.window = self.window
    }
}

// MARK: - Window & Win32 HWND Backing

/// A window surface backed by an `HWND` in Win32 (`AppKit.NSWindow`).
open class NSWindow: NSResponder {
    public var frame: NSRect
    public var title: String = ""
    public var isVisible: Bool = false
    public var styleMask: NSWindowStyleMask
    public var backingType: NSBackingStoreType
    
    /// Whether the custom title bar mode is active (full-size content view, custom chrome).
    public var titlebarAppearsTransparent: Bool = false
    public var titleVisibility: TitleVisibility = .visible

    public enum TitleVisibility: Sendable {
        case visible
        case hidden
    }

    #if canImport(WinSDK)
    public private(set) var hwnd: HWND?
    #endif

    public var contentView: NSView? {
        didSet {
            contentView?.window = self
        }
    }

    public init(
        contentRect: NSRect,
        styleMask: NSWindowStyleMask = [.titled, .closable, .resizable, .fullSizeContentView],
        backing: NSBackingStoreType = .buffered,
        defer flag: Bool = false
    ) {
        self.frame = contentRect
        self.styleMask = styleMask
        self.backingType = backing
        super.init()
        #if canImport(WinSDK)
        createNativeWindow()
        #endif
    }

    open func makeKeyAndOrderFront(_ sender: Any?) {
        self.isVisible = true
        #if canImport(WinSDK)
        if let hwnd {
            ShowWindow(hwnd, SW_SHOW)
            SetForegroundWindow(hwnd)
        }
        #endif
    }

    open func orderOut(_ sender: Any?) {
        self.isVisible = false
        #if canImport(WinSDK)
        if let hwnd {
            ShowWindow(hwnd, SW_HIDE)
        }
        #endif
    }

    open func miniaturize(_ sender: Any?) {
        #if canImport(WinSDK)
        if let hwnd {
            ShowWindow(hwnd, SW_MINIMIZE)
        }
        #endif
    }

    open func zoom(_ sender: Any?) {
        #if canImport(WinSDK)
        if let hwnd {
            if IsZoomed(hwnd) {
                ShowWindow(hwnd, SW_RESTORE)
            } else {
                ShowWindow(hwnd, SW_MAXIMIZE)
            }
        }
        #endif
    }

    open func close() {
        self.orderOut(nil)
        #if canImport(WinSDK)
        if let hwnd {
            DestroyWindow(hwnd)
        }
        #endif
    }

    /// Evaluates the hit-test result for custom chrome arbitration.
    open func hitTest(screenPoint: NSPoint) -> NSWindowHitTestResult {
        let resizeBorderWidth: Double = 8.0
        let titlebarHeight: Double = 38.0

        let localX = screenPoint.x - frame.origin.x
        let localY = screenPoint.y - frame.origin.y

        // Check resize borders
        let isLeft = localX < resizeBorderWidth
        let isRight = localX >= frame.size.width - resizeBorderWidth
        let isTop = localY < resizeBorderWidth
        let isBottom = localY >= frame.size.height - resizeBorderWidth

        if isTop && isLeft { return .topLeft }
        if isTop && isRight { return .topRight }
        if isBottom && isLeft { return .bottomLeft }
        if isBottom && isRight { return .bottomRight }
        if isLeft { return .left }
        if isRight { return .right }
        if isTop { return .top }
        if isBottom { return .bottom }

        // If in top region and title bar is transparent/custom, mark as caption for drag
        if titlebarAppearsTransparent && localY <= titlebarHeight {
            return .caption
        }

        return .client
    }

    #if canImport(WinSDK)
    private func createNativeWindow() {
        let className = "SAGCustomChromeWindowHostClass"
        let hInstance = GetModuleHandleW(nil)
        
        // Retain WS_THICKFRAME to allow Windows native resize handles and Aero Snap
        var dwStyle: DWORD = WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_THICKFRAME
        if styleMask.contains(.miniaturizable) {
            dwStyle |= WS_MINIMIZEBOX
        }
        if styleMask.contains(.resizable) {
            dwStyle |= WS_MAXIMIZEBOX
        }

        let hwnd = CreateWindowExW(
            WS_EX_APPWINDOW,
            className.wide,
            title.wide,
            dwStyle,
            Int32(frame.origin.x),
            Int32(frame.origin.y),
            Int32(frame.size.width),
            Int32(frame.size.height),
            nil,
            nil,
            hInstance,
            nil
        )
        self.hwnd = hwnd

        // Extend DWM frame into client area to preserve drop shadow and rounded corners
        if styleMask.contains(.fullSizeContentView) {
            var margins = MARGINS(cxLeftWidth: 0, cxRightWidth: 0, cyTopHeight: 1, cyBottomHeight: 0)
            DwmExtendFrameIntoClientArea(hwnd, &margins)
        }
    }
    #endif
}

// MARK: - Application & Win32 Message Loop

/// Application delegate protocol (`AppKit.NSApplicationDelegate`).
public protocol NSApplicationDelegate: AnyObject {
    func applicationDidFinishLaunching(_ notification: Any)
}

/// The singleton application manager, running the Win32 message loop on Windows (`AppKit.NSApplication`).
public final class NSApplication {
    public static let shared = NSApplication()
    public weak var delegate: (any NSApplicationDelegate)?
    public private(set) var isRunning: Bool = false

    private init() {}

    public func run() {
        self.isRunning = true
        delegate?.applicationDidFinishLaunching(())

        #if canImport(WinSDK)
        var msg = MSG()
        while isRunning && GetMessageW(&msg, nil, 0, 0) {
            TranslateMessage(&msg)
            DispatchMessageW(&msg)
        }
        #endif
    }

    public func stop(_ sender: Any? = nil) {
        self.isRunning = false
        #if canImport(WinSDK)
        PostQuitMessage(0)
        #endif
    }
}

public let NSApp = NSApplication.shared

// MARK: - Screen

/// An object that describes the attributes of a computer’s monitor (`AppKit.NSScreen`).
public final class NSScreen: Sendable {
    public let frame: NSRect
    public let scaleFactor: Double

    public init(frame: NSRect = NSRect(x: 0, y: 0, width: 1920, height: 1080), scaleFactor: Double = 1.0) {
        self.frame = frame
        self.scaleFactor = scaleFactor
    }

    public static var main: NSScreen? {
        NSScreen()
    }
}
#endif
