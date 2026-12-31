// SPDX-License-Identifier: Apache-2.0
// What the application asks of the system it runs on, on the systems where AtomicKit is not AppKit. The backend of the
// system installs it (on Windows, AtomicKitWin32 when the program loads); without one, the application runs headless.
#if !canImport(AppKit)
import Foundation
import AtomicGraphics

@MainActor
package protocol NSApplicationPlatform: AnyObject {
    /// Delivers the events of the system while `isRunning` says so.
    func runEventLoop(while isRunning: @escaping () -> Bool)
    /// Asks the loop of events to end.
    func stopEventLoop()
    /// Whether the system is in its dark look.
    var systemIsDark: Bool { get }
    /// Makes the cursor the one the pointer shows.
    func show(_ cursor: NSCursor)
    /// Shows `menu` as a context menu at `location` in `view`, and waits for it to close.
    func popUp(_ menu: NSMenu, positioning item: NSMenuItem?, at location: NSPoint, in view: NSView?) -> Bool
    /// Calls `step` with the progress of `duration`, from 0 to 1, and `done` when it ends.
    func animate(duration: TimeInterval, step: @escaping (Double) -> Void, done: @escaping () -> Void)
    /// The first event of the kinds in `mask` that already waits, taken out of the queue when `dequeue` says so.
    func nextEvent(matching mask: NSEventEventTypeMask, dequeue: Bool) -> NSEvent?
}

/// Shows popovers in windows of their own.
@MainActor
package protocol NSPopoverPresenter: AnyObject {
    func show(_ popover: NSPopover, relativeTo rect: NSRect, of view: NSView, preferredEdge: NSPopover.Edge)
    func updateContent(of popover: NSPopover)
    func place(_ popover: NSPopover)
    func close(_ popover: NSPopover)
}

extension NSApplication {
    /// The system the application runs on.
    package static var platform: (any NSApplicationPlatform)?

    /// The next event of the kinds in `mask` (`AppKit.NSApplication.nextEvent(matching:until:inMode:dequeue:)`).
    ///
    /// - Note: Pending in AtomicKit: it only looks at what already waits, without waiting until `expiration`; on
    ///   Windows it only finds moves of the pointer, and one taken out of the queue is not delivered.
    public func nextEvent(matching mask: NSEventEventTypeMask, until expiration: Date?, inMode mode: RunLoop.Mode,
                          dequeue deqFlag: Bool) -> NSEvent? {
        Self.platform?.nextEvent(matching: mask, dequeue: deqFlag)
    }
}

#if !canImport(AppKit)
extension NSApplication {
    /// Posted each time the app has gone over the messages of its windows, after each event
    /// (`AppKit.NSApplication.didUpdateNotification`).
    public static let didUpdateNotification = Notification.Name("NSApplicationDidUpdateNotification")
    /// Posted when the app becomes the one in front (`AppKit.NSApplication.didBecomeActiveNotification`).
    public static let didBecomeActiveNotification = Notification.Name("NSApplicationDidBecomeActiveNotification")
    /// Posted when another app comes in front (`AppKit.NSApplication.didResignActiveNotification`).
    public static let didResignActiveNotification = Notification.Name("NSApplicationDidResignActiveNotification")
}
#endif

extension NSEvent {
    /// Where the pointer is on the screen, in top-left screen coordinates. Any thread may ask.
    package nonisolated(unsafe) static var cursorLocationSource: (@Sendable () -> NSPoint)?
    /// The modifier keys held down now.
    package nonisolated(unsafe) static var modifierFlagsSource: (@Sendable () -> NSEventModifierFlags)?

    /// The modifier keys held down now, wherever the pointer is (`AppKit.NSEvent.modifierFlags`).
    public static var modifierFlags: NSEventModifierFlags { modifierFlagsSource?() ?? [] }
}

extension NSPopover {
    /// What shows popovers on this system.
    package static var presenter: (any NSPopoverPresenter)?
}
#endif
