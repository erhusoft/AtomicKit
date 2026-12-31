// SPDX-License-Identifier: Apache-2.0
#if !canImport(AppKit)
import Foundation

/// How a window takes part in spaces and full screen (`AppKit.NSWindow.CollectionBehavior`).
public struct NSWindowCollectionBehavior: OptionSet, Sendable, Hashable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }

    public static let canJoinAllSpaces = NSWindowCollectionBehavior(rawValue: 1 << 0)
    public static let moveToActiveSpace = NSWindowCollectionBehavior(rawValue: 1 << 1)
    public static let managed = NSWindowCollectionBehavior(rawValue: 1 << 2)
    public static let transient = NSWindowCollectionBehavior(rawValue: 1 << 3)
    public static let stationary = NSWindowCollectionBehavior(rawValue: 1 << 4)
    public static let participatesInCycle = NSWindowCollectionBehavior(rawValue: 1 << 5)
    public static let ignoresCycle = NSWindowCollectionBehavior(rawValue: 1 << 6)
    /// The window can be the one that fills the screen.
    public static let fullScreenPrimary = NSWindowCollectionBehavior(rawValue: 1 << 7)
    public static let fullScreenAuxiliary = NSWindowCollectionBehavior(rawValue: 1 << 8)
    /// The window never fills the screen: on Windows it has no maximize button.
    public static let fullScreenNone = NSWindowCollectionBehavior(rawValue: 1 << 9)
    public static let fullScreenAllowsTiling = NSWindowCollectionBehavior(rawValue: 1 << 11)
    public static let fullScreenDisallowsTiling = NSWindowCollectionBehavior(rawValue: 1 << 12)
}

extension NSWindow {
    public typealias CollectionBehavior = NSWindowCollectionBehavior
    public typealias StyleMask = NSWindowStyleMask

    /// How the window takes part in spaces and full screen (`AppKit.NSWindow.collectionBehavior`).
    public var collectionBehavior: NSWindowCollectionBehavior {
        get { collectionBehaviorStorage }
        set {
            guard newValue != collectionBehaviorStorage else { return }
            collectionBehaviorStorage = newValue
            #if os(Windows)
            NSWindow.platform?.collectionBehaviorDidChange(in: self)
            #endif
        }
    }

    /// The number of the window of the system, above 0 while there is one (`AppKit.NSWindow.windowNumber`).
    public var windowNumber: Int { backend?.windowNumber ?? 0 }

    public typealias OrderingMode = NSWindowOrderingMode

    /// The windows attached to this one (`AppKit.NSWindow.childWindows`).
    public var childWindows: [NSWindow]? { childWindowStorage.isEmpty ? nil : childWindowStorage }

    /// The window this one is attached to (`AppKit.NSWindow.parent`).
    public var parent: NSWindow? { parentWindowStorage }

    /// Attaches `childWin` to this window and shows it over it (`AppKit.NSWindow.addChildWindow(_:ordered:)`).
    ///
    /// - Note: Pending in AtomicKit: the child is shown over the window, owned by it; it does not move with it yet.
    public func addChildWindow(_ childWin: NSWindow, ordered place: NSWindow.OrderingMode) {
        childWin.parentWindowStorage?.removeChildWindow(childWin)
        childWindowStorage.append(childWin)
        childWin.parentWindowStorage = self
        #if os(Windows)
        NSWindow.platform?.addChildWindow(childWin, to: self)
        #endif
    }

    /// Detaches `childWin` from this window (`AppKit.NSWindow.removeChildWindow(_:)`).
    public func removeChildWindow(_ childWin: NSWindow) {
        guard let index = childWindowStorage.firstIndex(where: { $0 === childWin }) else { return }
        childWindowStorage.remove(at: index)
        childWin.parentWindowStorage = nil
        #if os(Windows)
        NSWindow.platform?.removeChildWindow(childWin, from: self)
        #endif
    }

    /// The screen the window is on (`AppKit.NSWindow.screen`).
    public var screen: NSScreen? {
        #if os(Windows)
        return NSWindow.platform?.screen(of: self)
        #else
        return nil
        #endif
    }

    /// A rectangle of the window on the screen (`AppKit.NSWindow.convertToScreen(_:)`). The screen coordinates go the
    /// way the window coordinates do: on Windows, down from the top left.
    public func convertToScreen(_ rect: NSRect) -> NSRect {
        NSRect(x: rect.origin.x + frame.origin.x, y: rect.origin.y + frame.origin.y, width: rect.size.width, height: rect.size.height)
    }

    /// A rectangle of the screen in the window (`AppKit.NSWindow.convertFromScreen(_:)`).
    public func convertFromScreen(_ rect: NSRect) -> NSRect {
        NSRect(x: rect.origin.x - frame.origin.x, y: rect.origin.y - frame.origin.y, width: rect.size.width, height: rect.size.height)
    }

    /// A point of the window on the screen (`AppKit.NSWindow.convertPoint(toScreen:)`).
    public func convertPoint(toScreen point: NSPoint) -> NSPoint {
        NSPoint(x: point.x + frame.origin.x, y: point.y + frame.origin.y)
    }

    /// A point of the screen in the window (`AppKit.NSWindow.convertPoint(fromScreen:)`).
    public func convertPoint(fromScreen point: NSPoint) -> NSPoint {
        NSPoint(x: point.x - frame.origin.x, y: point.y - frame.origin.y)
    }
}

/// Where a window goes among the others (`AppKit.NSWindow.OrderingMode`).
public enum NSWindowOrderingMode: Int, Sendable {
    case below = -1
    case out = 0
    case above = 1
}
#endif
