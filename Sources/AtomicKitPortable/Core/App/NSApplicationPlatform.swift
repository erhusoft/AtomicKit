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
}

extension NSEvent {
    /// Where the pointer is on the screen, in top-left screen coordinates. Any thread may ask.
    package nonisolated(unsafe) static var cursorLocationSource: (@Sendable () -> NSPoint)?
}

extension NSPopover {
    /// What shows popovers on this system.
    package static var presenter: (any NSPopoverPresenter)?
}
#endif
