import Foundation
import AtomicGraphics
#if canImport(WinSDK)
import WinSDK
#endif

import Foundation
@_exported import AtomicGraphics
@_exported import AtomicText
#if canImport(WinSDK)
import WinSDK
#endif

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
    public let keyCode: UInt16
    public let deltaX: Double
    public let deltaY: Double
    public let clickCount: Int
    #if os(Windows)
    /// Whether it comes from a key that is held.
    public internal(set) var isARepeat = false
    #endif

    public init(
        type: NSEventType,
        location: NSPoint,
        modifierFlags: NSEventModifierFlags = [],
        timestamp: TimeInterval = 0,
        windowNumber: Int = 0,
        characters: String? = nil,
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

