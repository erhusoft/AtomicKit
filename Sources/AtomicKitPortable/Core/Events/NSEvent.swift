import Foundation
import AtomicGraphics

import Foundation
@_exported import AtomicGraphics
// AtomicText is not handed on: its old CTFont, CTLine and CTRun would hide those of AtomicCoreText, which AtomicKit
// hands on instead, as AppKit hands on CoreText.
import AtomicText

public typealias NSRect = AtomicGraphics.CGRect
public typealias NSPoint = AtomicGraphics.CGPoint
public typealias NSSize = AtomicGraphics.CGSize

public typealias TimeInterval = Foundation.TimeInterval

// MARK: - Event Types & Modifiers

/// The type of an event (`AppKit.NSEvent.EventType`).
public enum NSEventType: UInt, Sendable {
    case leftMouseDown = 1       // WM_LBUTTONDOWN
    case leftMouseUp = 2         // WM_LBUTTONUP
    case rightMouseDown = 3      // WM_RBUTTONDOWN
    case rightMouseUp = 4        // WM_RBUTTONUP
    case mouseMoved = 5          // WM_MOUSEMOVE
    case leftMouseDragged = 6
    case rightMouseDragged = 7
    case mouseEntered = 8
    case mouseExited = 9
    case keyDown = 10            // WM_KEYDOWN
    case keyUp = 11              // WM_KEYUP
    case flagsChanged = 12
    case scrollWheel = 22        // WM_MOUSEWHEEL
    case otherMouseDown = 25
    case otherMouseUp = 26
    case otherMouseDragged = 27
}

/// Modifier keys pressed during an event (`AppKit.NSEvent.ModifierFlags`).
public struct NSEventModifierFlags: OptionSet, Sendable {
    public let rawValue: UInt

    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    public static let capsLock = NSEventModifierFlags(rawValue: 1 << 16)
    public static let shift = NSEventModifierFlags(rawValue: 1 << 17)
    public static let control = NSEventModifierFlags(rawValue: 1 << 18)
    public static let option = NSEventModifierFlags(rawValue: 1 << 19)
    public static let command = NSEventModifierFlags(rawValue: 1 << 20)
    public static let numericPad = NSEventModifierFlags(rawValue: 1 << 21)
}

/// An object that represents user input like mouse clicks, mouse movement, and keyboard strokes (`AppKit.NSEvent`).
public final class NSEvent: @unchecked Sendable {
    public let type: NSEventType
    public let locationInWindow: NSPoint
    public let modifierFlags: NSEventModifierFlags
    public let timestamp: TimeInterval
    public let windowNumber: Int
    public let characters: String?
    /// The characters of the key with no modifier but Shift (`AppKit.NSEvent.charactersIgnoringModifiers`).
    public let charactersIgnoringModifiers: String?
    public let keyCode: UInt16
    public let deltaX: Double
    public let deltaY: Double
    public let clickCount: Int
    #if os(Windows)
    /// Whether it comes from a key that is held.
    public package(set) var isARepeat = false
    /// The window that the event came to (`AppKit.NSEvent.window`). Only the main thread touches it.
    public internal(set) nonisolated(unsafe) weak var window: NSWindow?
    /// How much the wheel or the touchpad scrolled sideways (`AppKit.NSEvent.scrollingDeltaX`). The wheel of a mouse
    /// comes in lines, not in points.
    public var scrollingDeltaX: Double { deltaX }
    /// How much the wheel or the touchpad scrolled (`AppKit.NSEvent.scrollingDeltaY`).
    public var scrollingDeltaY: Double { deltaY }
    /// Whether the deltas come in points, as those of a touchpad do (`AppKit.NSEvent.hasPreciseScrollingDeltas`).
    public var hasPreciseScrollingDeltas: Bool { false }
    #endif

    public init(
        type: NSEventType,
        location: NSPoint,
        modifierFlags: NSEventModifierFlags = [],
        timestamp: TimeInterval = 0,
        windowNumber: Int = 0,
        characters: String? = nil,
        charactersIgnoringModifiers: String? = nil,
        keyCode: UInt16 = 0,
        deltaX: Double = 0,
        deltaY: Double = 0,
        clickCount: Int = 1
    ) {
        self.type = type
        self.locationInWindow = location
        self.modifierFlags = modifierFlags
        self.timestamp = timestamp
        self.windowNumber = windowNumber
        self.characters = characters
        self.charactersIgnoringModifiers = charactersIgnoringModifiers ?? characters
        self.keyCode = keyCode
        self.deltaX = deltaX
        self.deltaY = deltaY
        self.clickCount = clickCount
    }

    public static func mouseEvent(
        with type: NSEventType,
        location: NSPoint,
        modifierFlags: NSEventModifierFlags = [],
        timestamp: TimeInterval = 0,
        windowNumber: Int = 0,
        context: Any? = nil,
        eventNumber: Int = 0,
        clickCount: Int = 1,
        pressure: Float = 1.0
    ) -> NSEvent? {
        NSEvent(
            type: type,
            location: location,
            modifierFlags: modifierFlags,
            timestamp: timestamp,
            windowNumber: windowNumber,
            clickCount: clickCount
        )
    }
}

// MARK: - Local Monitors of the Events (Windows)

#if os(Windows)
/// A set of the types of events, to hear some of them alone (`AppKit.NSEvent.EventTypeMask`).
public struct NSEventEventTypeMask: OptionSet, Sendable {
    public let rawValue: UInt

    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    public init(_ type: NSEventType) {
        self.init(rawValue: 1 << type.rawValue)
    }

    public static let leftMouseDown = Self(.leftMouseDown)
    public static let leftMouseUp = Self(.leftMouseUp)
    public static let rightMouseDown = Self(.rightMouseDown)
    public static let rightMouseUp = Self(.rightMouseUp)
    public static let mouseMoved = Self(.mouseMoved)
    public static let leftMouseDragged = Self(.leftMouseDragged)
    public static let rightMouseDragged = Self(.rightMouseDragged)
    public static let mouseEntered = Self(.mouseEntered)
    public static let mouseExited = Self(.mouseExited)
    public static let keyDown = Self(.keyDown)
    public static let keyUp = Self(.keyUp)
    public static let flagsChanged = Self(.flagsChanged)
    public static let scrollWheel = Self(.scrollWheel)
    public static let otherMouseDown = Self(.otherMouseDown)
    public static let otherMouseUp = Self(.otherMouseUp)
    public static let otherMouseDragged = Self(.otherMouseDragged)
}

extension NSEvent {
    /// A set of the types of events (`AppKit.NSEvent.EventTypeMask`).
    public typealias EventTypeMask = NSEventEventTypeMask
}

/// One hearer of the events that the windows of the app get, started with `NSEvent.addLocalMonitorForEvents`.
final class NSEventLocalMonitor: @unchecked Sendable {
    let mask: NSEventEventTypeMask
    let handler: @MainActor (NSEvent) -> NSEvent?
    /// Taken out by `removeMonitor`, so a late event never goes to a monitor that is no more.
    var isActive = true

    init(mask: NSEventEventTypeMask, handler: @escaping @MainActor (NSEvent) -> NSEvent?) {
        self.mask = mask
        self.handler = handler
    }
}

extension NSEvent {
    private static let monitorLock = NSLock()
    nonisolated(unsafe) private static var localMonitors: [NSEventLocalMonitor] = []

    /// Starts to give the events of the types in `mask` to `handler` before the windows hand them to their views;
    /// an event that the handler answers with `nil` stays with the app alone
    /// (`AppKit.NSEvent.addLocalMonitorForEvents(matching:handler:)`).
    public static func addLocalMonitorForEvents(matching mask: NSEventEventTypeMask,
                                                handler: @escaping @MainActor (NSEvent) -> NSEvent?) -> Any {
        let monitor = NSEventLocalMonitor(mask: mask, handler: handler)
        monitorLock.lock()
        localMonitors.append(monitor)
        monitorLock.unlock()
        return monitor
    }

    /// Takes a monitor out, so the events it heard go on to the windows as always (`AppKit.NSEvent.removeMonitor`).
    public static func removeMonitor(_ eventMonitor: Any) {
        guard let monitor = eventMonitor as? NSEventLocalMonitor else { return }
        monitorLock.lock()
        monitor.isActive = false
        localMonitors.removeAll { $0 === monitor }
        monitorLock.unlock()
    }

    /// Puts `event` through the monitors that hear its type, in the order they started; `nil` means that one of them
    /// took it for itself.
    @MainActor package static func throughLocalMonitors(_ event: NSEvent) -> NSEvent? {
        let mask = NSEventEventTypeMask(rawValue: 1 << event.type.rawValue)
        monitorLock.lock()
        let monitors = localMonitors.filter { $0.isActive && $0.mask.contains(mask) }
        monitorLock.unlock()
        var heard = event
        for monitor in monitors {
            guard let next = monitor.handler(heard) else { return nil }
            heard = next
        }
        return heard
    }
}
#endif

