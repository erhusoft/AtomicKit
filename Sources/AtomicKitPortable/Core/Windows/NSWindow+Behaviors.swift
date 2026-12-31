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
}
#endif
