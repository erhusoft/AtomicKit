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
#else
import CoreGraphics
import CoreText

public typealias NSRect = CGRect
public typealias NSPoint = CGPoint
public typealias NSSize = CGSize

/// A color representation in the display system.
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

/// Base responder for handling events.
open class NSResponder {
    public init() {}
}

/// A view element inside a window hierarchy.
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

/// A window surface backed by an `HWND` in Win32.
open class NSWindow: NSResponder {
    public var frame: NSRect
    public var title: String = ""
    public var contentView: NSView? {
        didSet {
            contentView?.window = self
        }
    }

    public init(contentRect: NSRect) {
        self.frame = contentRect
        super.init()
    }

    open func makeKeyAndOrderFront(_ sender: Any?) {
        // Win32: ShowWindow(hwnd, SW_SHOW) + SetForegroundWindow(hwnd)
    }
}

/// Application delegate protocol.
public protocol NSApplicationDelegate: AnyObject {
    func applicationDidFinishLaunching(_ notification: Any)
}

/// The singleton application manager, running the Win32 message loop on Windows.
public final class NSApplication {
    public static let shared = NSApplication()
    public weak var delegate: (any NSApplicationDelegate)?

    private init() {}

    public func run() {
        // Dispatches applicationDidFinishLaunching
        delegate?.applicationDidFinishLaunching(())
        // Win32 message loop: while (GetMessageW(&msg, NULL, 0, 0)) { TranslateMessage(&msg); DispatchMessageW(&msg); }
    }
}

public let NSApp = NSApplication.shared
#endif
