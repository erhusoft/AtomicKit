import Foundation
import AtomicGraphics

/// The surface operations that a window hands to its platform backend.
///
/// A window that has a backend uses it instead of the native window code, so the window logic can run on any platform
/// (for example a headless backend in tests) without creating an `HWND` or an `NSWindow`.
@MainActor
package protocol WindowBackend: AnyObject {
    /// Whether a window of the system stands behind it. The headless backend of the tests has none.
    var hostsNativeWindow: Bool { get }
    /// The number of the window of the system, above 0 while there is one (`AppKit.NSWindow.windowNumber`).
    var windowNumber: Int { get }
    /// Shows the window on screen.
    func present()
    /// Releases the surface and closes the window.
    func close()
    /// Moves the window to a screen position.
    func move(to point: NSPoint)
    /// Resizes the content area to an already clamped size.
    func setContentSize(_ size: NSSize)
    /// Minimizes the window.
    func miniaturize()
    /// Zooms (maximizes or restores) the window.
    func zoom()

    // What follows only has meaning for a window of the system; a backend that has none takes the defaults, which do
    // nothing, so the headless backend records the six operations above and only those.

    /// Takes the window off the screen without closing it.
    func orderOut()
    /// Whether the window fills the screen it is zoomed on.
    var isZoomed: Bool { get }
    /// Puts the window at a level of the z-order.
    func setLevel(_ level: NSWindow.Level)
    /// Gives the window an opacity, from 0 (invisible) to 1 (opaque).
    func setAlpha(_ alpha: AtomicGraphics.CGFloat)
    /// The look of the window changed: its frame takes it, and the window is drawn again.
    func appearanceDidChange()
    /// The content of the window is to be drawn again.
    func setNeedsDisplay()
}

extension WindowBackend {
    package var hostsNativeWindow: Bool { false }
    package var windowNumber: Int { 0 }
    package func orderOut() {}
    package var isZoomed: Bool { false }
    package func setLevel(_ level: NSWindow.Level) {}
    package func setAlpha(_ alpha: AtomicGraphics.CGFloat) {}
    package func appearanceDidChange() {}
    package func setNeedsDisplay() {}
}
