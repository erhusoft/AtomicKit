// SPDX-License-Identifier: Apache-2.0
#if os(Windows)
import Foundation
import AtomicGraphics

/// What a window asks of the system it runs on beyond its surface (`WindowBackend`): making its native window, and the
/// title bar, toolbar, sheets and popovers that AtomicKit draws itself there. AtomicKitWin32 installs the one of
/// Windows (`NSWindow.platform`); without one, the window is only its portable state, as in the tests.
@MainActor
package protocol NSWindowPlatform {
    /// Makes the native window of a window that has none, and its backend.
    func makeNativeWindow(for window: NSWindow)
    /// Makes the native window if the window has none yet and is to have one.
    func ensureNativeWindow(for window: NSWindow)
    /// Lays the content view out under the title bar and the toolbar.
    func placeContent(of window: NSWindow)
    /// The toolbar, the title or the title bar changed: the window lays its toolbar out again.
    func toolbarItemsDidChange(in window: NSWindow)
    /// The accessory views of the titlebar changed.
    func titlebarAccessoriesDidChange(in window: NSWindow)
    /// The style mask changed from `old`: the window takes its buttons and its frame from it.
    func styleDidChange(in window: NSWindow, from old: NSWindowStyleMask)
    /// The collection behavior changed: the window can go full size or not.
    func collectionBehaviorDidChange(in window: NSWindow)
    /// The height of the title bar, the toolbar and the bars under it, whether or not the content goes under them.
    func titlebarHeight(of window: NSWindow) -> Double
    /// Shows `child` over `parent`, owned by it.
    func addChildWindow(_ child: NSWindow, to parent: NSWindow)
    /// `child` is no longer owned by `parent`.
    func removeChildWindow(_ child: NSWindow, from parent: NSWindow)
    /// The screen the window is on.
    func screen(of window: NSWindow) -> NSScreen?
    /// A view of the window took or gave up drop types.
    func draggedTypesDidChange(in window: NSWindow)
    /// Runs a drag that began in a view of the window.
    func beginDraggingSession(_ session: NSDraggingSession, in window: NSWindow)
    /// The elements of accessibility of the content of the window changed.
    func accessibilityDidChange(in window: NSWindow)
    /// The look changed: the toolbar takes it.
    func toolbarAppearanceDidChange(in window: NSWindow)
    /// The window closes: its sheets and popovers let go of it.
    func windowWillClose(_ window: NSWindow)
    /// Whether the window draws its own title bar.
    func hasOwnTitlebar(_ window: NSWindow) -> Bool
    /// The height above the content that the title bar and the toolbar take.
    func reservedTopHeight(of window: NSWindow) -> Double
    /// The height of the title bar and where its buttons start, for hit testing; nil when it has no title bar of its own.
    func titlebarHitMetrics(of window: NSWindow) -> (height: Double, buttonLeft: Double, buttonTop: Double)?
    /// Where the content goes when the window is the one of a popover.
    func popoverContentFrame(of window: NSWindow) -> NSRect?
    /// The item of the toolbar that takes an event, if one does.
    func toolbarTarget(of window: NSWindow, for event: NSEvent) -> NSView?
    /// Where the pointer is now, in the coordinates of the window.
    func mouseLocation(in window: NSWindow) -> NSPoint
    /// A visual effect view that shows what is behind the window came, went, moved or changed its size.
    func behindWindowMaterialsDidChange(in window: NSWindow)
    /// The sheet shown over the window, and the window it is a sheet of.
    func attachedSheet(of window: NSWindow) -> NSWindow?
    func sheetParent(of window: NSWindow) -> NSWindow?
    /// Whether the window is minimized, and whether it stands for the app.
    func isMiniaturized(_ window: NSWindow) -> Bool
    func isMainWindow(_ window: NSWindow) -> Bool
    /// Moves and sizes the window on the screen.
    func setFrame(of window: NSWindow, to frame: NSRect, display: Bool)
    /// Shows `sheet` over `window`, as a sheet or a centered alert.
    func presentSheet(_ sheet: NSWindow, over window: NSWindow, isAlert: Bool, animates: Bool, onCancel: (() -> Void)?,
                      completionHandler: ((NSApplication.ModalResponse) -> Void)?)
    /// Takes `sheet` off `window`.
    func dismissSheet(_ sheet: NSWindow, from window: NSWindow, returnCode: NSApplication.ModalResponse)
    /// Puts the sheet at `size`, in the middle of the window it is over.
    func resizeSheet(_ sheet: NSWindow, to size: NSSize)
}

extension NSWindow {
    /// The platform of the windows, which AtomicKitWin32 installs.
    package static var platform: (any NSWindowPlatform)?

    /// Where the pointer is now, in the coordinates of the window, whatever events are waiting
    /// (`AppKit.NSWindow.mouseLocationOutsideOfEventStream`). The origin is at the top left on Windows.
    public var mouseLocationOutsideOfEventStream: NSPoint {
        Self.platform?.mouseLocation(in: self) ?? NSPoint(x: 0, y: 0)
    }
}
#endif
