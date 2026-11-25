import Foundation
import WinCoreGraphics

/// The surface operations that a window hands to its platform backend.
///
/// A window that has a backend uses it instead of the native window code, so the window logic can run on any platform
/// (for example a headless backend in tests) without creating an `HWND` or an `NSWindow`.
public protocol WindowBackend: AnyObject {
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
}
